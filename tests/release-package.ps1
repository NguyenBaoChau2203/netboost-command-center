#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$releaseBuilderPath = Join-Path $repoRoot 'tools\Build-NetBoostRelease.ps1'
$testRoot = Join-Path $repoRoot 'build\release-tests'
$extractRoot = Join-Path $testRoot 'extracted'
$assertions = 0

function Assert-True {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
    $script:assertions++
}

function Assert-Equal {
    param(
        $Expected,
        $Actual,
        [string]$Message
    )

    if ($Expected -cne $Actual) {
        throw "Assertion failed: $Message. Expected '$Expected', got '$Actual'."
    }
    $script:assertions++
}

if (-not (Test-Path -LiteralPath $releaseBuilderPath -PathType Leaf)) {
    throw "Release builder is missing: $releaseBuilderPath"
}

if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
[void](New-Item -ItemType Directory -Path $testRoot)

try {
    $release = & $releaseBuilderPath -OutputDirectory $testRoot
    $zipPath = Join-Path $testRoot 'NetBoost-Command-Center-v1.3.0.zip'
    $checksumPath = "$zipPath.sha256"

    Assert-True (Test-Path -LiteralPath $zipPath -PathType Leaf) 'release builder produces the v1.3.0 ZIP'
    Assert-True (Test-Path -LiteralPath $checksumPath -PathType Leaf) 'release builder produces the SHA-256 file'
    Assert-Equal ([IO.Path]::GetFullPath($zipPath)) ([IO.Path]::GetFullPath($release.ZipPath)) 'release metadata identifies the ZIP'

    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractRoot -Force

    $requiredFiles = @(
        'NetBoost Command Center.exe',
        'bin\NetBoost.Gui.exe',
        'NetBoost_Command_Center.bat',
        'LICENSE',
        'README.md',
        'assets\brand\netboost-mochi-cat.ico',
        'assets\brand\netboost-mochi-cat.png',
        'docs\releases\v1.3.0.md',
        'docs\mole-cli.md',
        'docs\win11debloat-cli.md',
        'src\powershell\NetBoost_Command_Center.ps1',
        'src\powershell\NetBoost.GuiBridge.ps1',
        'src\powershell\NetBoost.Ui.ps1',
        'src\powershell\NetBoost.Cleanup.ps1',
        'src\powershell\NetBoost.Mole.ps1',
        'src\powershell\NetBoost.Win11Debloat.ps1',
        'src\powershell\NetBoost.NetworkThrottle.ps1',
        'src\powershell\NetBoost.State.ps1',
        'src\powershell\NetBoost.CS2.ps1',
        'src\powershell\NetBoost.CS2Priority.ps1',
        'src\native\NetBoost.NvidiaDrs.cs',
        'src\native\NetBoost.Ipv4Probe.cs',
        'src\native\NetBoost.CleanupDirectory.cs',
        'src\native\NetBoost.ConsoleSpinner.cs',
        'assets\licenses\NVIDIA-NVAPI.txt',
        'docs\cs2-preparation.md',
        'docs\cs2-research.md',
        'src\powershell\README.md',
        'tools\Create-NetBoostShortcut.ps1'
    )
    foreach ($relativePath in $requiredFiles) {
        Assert-True (Test-Path -LiteralPath (Join-Path $extractRoot $relativePath) -PathType Leaf) "release contains $relativePath"
    }

    $developmentFiles = @(Get-ChildItem -LiteralPath $extractRoot -Recurse -File | Where-Object {
        $_.Extension -in @('.ts', '.tsx') -or
        $_.Name -in @('package.json', 'package-lock.json', 'pnpm-lock.yaml') -or
        $_.FullName -match '[\\/]node_modules[\\/]'
    })
    Assert-Equal 0 $developmentFiles.Count 'release excludes JavaScript dependencies and development files'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $extractRoot 'src\web'))) 'terminal release must not contain a Web UI'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $extractRoot 'src\backend'))) 'terminal release must not contain an HTTP backend'
    Assert-Equal 0 @(Get-ChildItem -LiteralPath $extractRoot -Recurse -File | Where-Object { $_.Extension -in @('.html','.css','.js','.ts','.tsx') }).Count 'terminal release contains no browser assets'

    $exePath = Join-Path $extractRoot 'NetBoost Command Center.exe'
    $version = [Diagnostics.FileVersionInfo]::GetVersionInfo($exePath)
    Assert-Equal '1.3.0' $version.ProductVersion 'packaged EXE reports product version 1.3.0'

    $guiExePath = Join-Path $extractRoot 'bin\NetBoost.Gui.exe'
    $guiVersion = [Diagnostics.FileVersionInfo]::GetVersionInfo($guiExePath)
    Assert-Equal '1.3.0' $guiVersion.ProductVersion 'packaged GUI EXE reports product version 1.3.0'

    foreach ($relativePath in @(
        'src\powershell\NetBoost_Command_Center.ps1',
        'src\powershell\NetBoost.GuiBridge.ps1',
        'src\powershell\NetBoost.Ui.ps1',
        'src\powershell\NetBoost.Cleanup.ps1',
        'src\powershell\NetBoost.Mole.ps1',
        'src\powershell\NetBoost.Win11Debloat.ps1',
        'src\powershell\NetBoost.NetworkThrottle.ps1',
        'src\powershell\NetBoost.State.ps1',
        'src\powershell\NetBoost.CS2.ps1',
        'src\powershell\NetBoost.CS2Priority.ps1',
        'tools\Create-NetBoostShortcut.ps1'
    )) {
        $tokens = $null
        $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile(
            (Join-Path $extractRoot $relativePath),
            [ref]$tokens,
            [ref]$errors)
        Assert-Equal 0 $errors.Count "packaged $relativePath passes the PowerShell parser"
    }

    $shortcutPath = Join-Path $testRoot 'NetBoost Command Center.lnk'
    & (Join-Path $extractRoot 'tools\Create-NetBoostShortcut.ps1') -ShortcutPath $shortcutPath | Out-Null
    Assert-True (Test-Path -LiteralPath $shortcutPath -PathType Leaf) 'packaged shortcut helper creates a shortcut'

    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($shortcutPath)
    try {
        Assert-Equal ([IO.Path]::GetFullPath($exePath)) ([IO.Path]::GetFullPath($shortcut.TargetPath)) 'packaged shortcut targets the EXE'
    } finally {
        if ([Runtime.InteropServices.Marshal]::IsComObject($shortcut)) {
            [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shortcut)
        }
        if ([Runtime.InteropServices.Marshal]::IsComObject($shell)) {
            [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shell)
        }
    }

    $actualHash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $checksumLine = (Get-Content -LiteralPath $checksumPath -Raw).Trim()
    Assert-Equal "$actualHash  NetBoost-Command-Center-v1.3.0.zip" $checksumLine 'checksum file matches the release ZIP'
    Assert-Equal $actualHash $release.Sha256 'release metadata reports the ZIP checksum'

    # Verify extracted portable ZIP executes reliably via NetBoost_Command_Center.bat
    # even when the extraction folder contains spaces, ampersands, and single quotes.
    function Invoke-BatchFile {
        param(
            [string]$WorkingDirectory,
            [string]$ArgumentsLine
        )
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $env:ComSpec
        $psi.Arguments = '/d /c "call NetBoost_Command_Center.bat ' + $ArgumentsLine + '"'
        $psi.WorkingDirectory = $WorkingDirectory
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $proc = [Diagnostics.Process]::Start($psi)
        try {
            $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
            $stderrTask = $proc.StandardError.ReadToEndAsync()
            if (-not $proc.WaitForExit(30000)) {
                try { $proc.Kill() } catch {}
                throw "Batch invocation timed out for: $ArgumentsLine"
            }
            return [pscustomobject]@{
                ExitCode = $proc.ExitCode
                Output = ($stdoutTask.Result + "`n" + $stderrTask.Result)
            }
        } finally {
            $proc.Dispose()
        }
    }

    $specialExtractRoot = Join-Path $testRoot "NetBoost (portable) & 'zip' run"
    Expand-Archive -LiteralPath $zipPath -DestinationPath $specialExtractRoot -Force
    $sampleNip = Join-Path $testRoot 'sample profile.nip'
    [IO.File]::WriteAllText($sampleNip, '<ArrayOfProfile><Profile><ProfileName>Base Profile</ProfileName><Executeables/><Settings><ProfileSetting><SettingID>274197361</SettingID><SettingValue>1</SettingValue><ValueType>Dword</ValueType></ProfileSetting></Settings></Profile></ArrayOfProfile>')

    $batHelp = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--help'
    Assert-Equal 0 $batHelp.ExitCode 'extracted BAT --help exits 0 from path with spaces and special characters'
    Assert-True ($batHelp.Output.Contains('NetBoost Command Center v1.3.0')) 'extracted BAT --help prints version header'

    $batEnHelp = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--lang en --help'
    Assert-Equal 0 $batEnHelp.ExitCode 'extracted BAT --lang en --help exits 0'

    $batStatus = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--status'
    Assert-Equal 0 $batStatus.ExitCode 'extracted BAT --status exits 0'

    $batDash = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--dashboard'
    Assert-Equal 0 $batDash.ExitCode 'extracted BAT --dashboard exits 0'

    $batThrottle = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--check-throttle'
    Assert-Equal 0 $batThrottle.ExitCode 'extracted BAT --check-throttle exits 0'
    Assert-True ($batThrottle.Output.Contains('network-throttling-index')) 'extracted BAT --check-throttle prints network throttle checks'

    $batAudit = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine ('--cs2-audit-profile "' + $sampleNip + '"')
    Assert-Equal 0 $batAudit.ExitCode 'extracted BAT --cs2-audit-profile exits 0'
    Assert-True ($batAudit.Output.Contains('"SafeToApply":  false')) 'extracted BAT --cs2-audit-profile outputs NIP audit JSON'

    $batConflict = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--status --google'
    Assert-Equal 2 $batConflict.ExitCode 'extracted BAT rejects conflicting CLI flags with exit code 2'

    $batMissingLang = Invoke-BatchFile -WorkingDirectory $specialExtractRoot -ArgumentsLine '--lang'
    Assert-Equal 2 $batMissingLang.ExitCode 'extracted BAT rejects missing --lang value with exit code 2'

    $incompleteRoot = Join-Path $testRoot 'NetBoost (incomplete) & test'
    [void](New-Item -ItemType Directory -Path $incompleteRoot)
    Copy-Item -LiteralPath (Join-Path $specialExtractRoot 'NetBoost_Command_Center.bat') -Destination $incompleteRoot
    $batMissingScript = Invoke-BatchFile -WorkingDirectory $incompleteRoot -ArgumentsLine '--help'
    Assert-Equal 2 $batMissingScript.ExitCode 'incomplete BAT extraction exits 2 without hanging on pause'
    Assert-True ($batMissingScript.Output.Contains((Join-Path $incompleteRoot 'src\powershell\NetBoost_Command_Center.ps1'))) 'missing script diagnostic contains its full path'
} finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

[pscustomobject]@{
    ok = $true
    assertions = $assertions
    version = '1.3.0'
    exe = 'packaged'
    shortcut = 'verified'
    checksum = 'verified'
} | ConvertTo-Json -Depth 4
