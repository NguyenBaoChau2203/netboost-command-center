#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$guiBuilderPath = Join-Path $repoRoot 'tools\Build-NetBoostGui.ps1'
$launcherSourcePath = Join-Path $repoRoot 'src\launcher\NetBoost.Launcher.cs'
$bridgePath = Join-Path $repoRoot 'src\powershell\NetBoost.GuiBridge.ps1'
$iconPath = Join-Path $repoRoot 'assets\brand\netboost-mochi-cat.ico'
$pngPath = Join-Path $repoRoot 'assets\brand\netboost-mochi-cat.png'
$testRoot = Join-Path $repoRoot 'build\gui-tests'
$exeOutputPath = Join-Path $testRoot 'NetBoost.Gui.exe'

$script:assertions = 0

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
    $script:assertions++
}

function Assert-Equal {
    param($Expected, $Actual, [string]$Message)
    if ($Expected -cne $Actual) {
        throw "Assertion failed: $Message. Expected '$Expected', got '$Actual'."
    }
    $script:assertions++
}

foreach ($required in @($guiBuilderPath, $launcherSourcePath, $bridgePath, $iconPath, $pngPath)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required GUI test asset missing: $required"
    }
}

# 1. Verify launcher routing policy against NetBoost.Launcher.cs
Add-Type -Path $launcherSourcePath -ReferencedAssemblies @('System.dll', 'System.Drawing.dll', 'System.Windows.Forms.dll')
Assert-True ([NetBoostLauncher.Program]::ShouldLaunchGui($null)) 'Empty launcher invocation opens the desktop GUI.'
Assert-True ([NetBoostLauncher.Program]::ShouldLaunchGui([string[]]@())) 'Zero arguments open the desktop GUI.'
Assert-True ([NetBoostLauncher.Program]::ShouldLaunchGui([string[]]@('--gui', '--dark', '--lang', 'en'))) 'GUI theme and language options route to the GUI.'
Assert-True (-not [NetBoostLauncher.Program]::ShouldLaunchGui([string[]]@('--cli'))) '--cli forces terminal PowerShell mode.'
Assert-True (-not [NetBoostLauncher.Program]::ShouldLaunchGui([string[]]@('--auto-dns'))) 'CLI action flags continue routing to PowerShell directly.'
Assert-True (-not [NetBoostLauncher.Program]::ShouldLaunchGui([string[]]@('--help'))) '--help continues routing to PowerShell.'

$strippedGui = [NetBoostLauncher.Program]::StripLauncherModeArgs([string[]]@('--gui', '--dark', '--lang', 'vi'))
Assert-Equal '--dark --lang vi' ($strippedGui -join ' ') 'StripLauncherModeArgs preserves GUI options.'
$strippedCli = [NetBoostLauncher.Program]::StripLauncherModeArgs([string[]]@('--cli', '--lang', 'en'))
Assert-Equal '--lang en' ($strippedCli -join ' ') 'StripLauncherModeArgs strips --cli before forwarding.'

$guiStartInfo = [NetBoostLauncher.Program]::CreateGuiStartInfo($repoRoot, [string[]]@('--dark'))
Assert-True ($guiStartInfo.FileName.EndsWith('NetBoost.Gui.exe', [StringComparison]::OrdinalIgnoreCase)) 'Launcher CreateGuiStartInfo targets NetBoost.Gui.exe.'
Assert-True (-not $guiStartInfo.UseShellExecute) 'Launcher CreateGuiStartInfo avoids shell execute.'

# 2. Verify PowerShell GUI bridge parser and read-only / confirmation-gate contracts
$tokens = $null
$parseErrors = $null
[void][Management.Automation.Language.Parser]::ParseFile($bridgePath, [ref]$tokens, [ref]$parseErrors)
Assert-Equal 0 $parseErrors.Count 'NetBoost.GuiBridge.ps1 passes PowerShell parser with zero errors'

function Invoke-BridgeCli {
    param([string[]]$CliArgs)
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File $bridgePath @CliArgs 2>&1
    $exit = $LASTEXITCODE
    $jsonLine = @($out | Where-Object { $_ -like '__NETBOOST_GUI_JSON__:*' }) | Select-Object -Last 1
    return [pscustomobject]@{
        ExitCode = $exit
        RawLines = @($out)
        JsonLine = $jsonLine
        Payload = if ($jsonLine) { $jsonLine.Substring('__NETBOOST_GUI_JSON__:'.Length) | ConvertFrom-Json } else { $null }
    }
}

$dashCall = Invoke-BridgeCli -CliArgs @('-Action', 'dashboard', '-Lang', 'VI')
Assert-Equal 0 $dashCall.ExitCode 'Bridge dashboard action exits 0 cleanly'
Assert-True ($null -ne $dashCall.Payload -and $dashCall.Payload.Ok -eq $true) 'Bridge dashboard emits valid __NETBOOST_GUI_JSON__ payload'
Assert-Equal 0 @($dashCall.RawLines | Where-Object { $_ -like '*Usage:*' }).Count 'Bridge suppresses CLI help banner noise during import'

$catCall = Invoke-BridgeCli -CliArgs @('-Action', 'cleanup-catalog', '-Lang', 'EN')
Assert-Equal 0 $catCall.ExitCode 'Bridge cleanup-catalog action exits 0'
Assert-Equal 9 @($catCall.Payload.Actions).Count 'Bridge exposes all 9 cleanup center tiers/actions'

$throttleCall = Invoke-BridgeCli -CliArgs @('-Action', 'throttle-status', '-Lang', 'EN')
Assert-Equal 0 $throttleCall.ExitCode 'Bridge throttle-status action exits 0'
Assert-Equal 7 @($throttleCall.Payload.Items).Count 'Bridge exposes all 7 network throttle diagnostic checks'

$toolsCall = Invoke-BridgeCli -CliArgs @('-Action', 'tools-status', '-Lang', 'VI')
Assert-Equal 0 $toolsCall.ExitCode 'Bridge tools-status action exits 0'
Assert-True ($null -ne $toolsCall.Payload.Mole -and $null -ne $toolsCall.Payload.Win11Debloat) 'Bridge tools-status inspects optional tools read-only'

$unconfirmedCleanup = Invoke-BridgeCli -CliArgs @('-Action', 'cleanup-run', '-CleanupChoice', '7', '-Lang', 'EN')
Assert-Equal 1 $unconfirmedCleanup.ExitCode 'Bridge rejects unconfirmed advanced DISM cleanup with exit 1'
Assert-Equal 'CONFIRMATION_REQUIRED' $unconfirmedCleanup.Payload.ErrorCode 'Bridge enforces CONFIRMATION_REQUIRED before execution'

# 3. Build GUI EXE and verify binary, icon, manifest PNG, theme contrast, and STA WPF MainWindow
if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
[void](New-Item -ItemType Directory -Path $testRoot)

try {
    $buildMeta = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guiBuilderPath -OutputPath $exeOutputPath
    if ($LASTEXITCODE -ne 0) {
        throw "Build-NetBoostGui.ps1 exited with code $LASTEXITCODE."
    }

    Assert-True (Test-Path -LiteralPath $exeOutputPath -PathType Leaf) 'GUI build produces NetBoost.Gui.exe'
    $version = [Diagnostics.FileVersionInfo]::GetVersionInfo($exeOutputPath)
    Assert-Equal '1.3.0.0' $version.FileVersion 'GUI EXE FileVersion is 1.3.0.0'
    Assert-Equal '1.3.0' $version.ProductVersion 'GUI EXE ProductVersion is 1.3.0'
    Assert-Equal 'NetBoost Command Center' $version.ProductName 'GUI EXE ProductName is branded'

    [byte[]]$peBytes = [IO.File]::ReadAllBytes($exeOutputPath)
    $peOffset = [BitConverter]::ToInt32($peBytes, 0x3c)
    $subsystem = [BitConverter]::ToUInt16($peBytes, $peOffset + 24 + 68)
    Assert-Equal 2 $subsystem 'GUI EXE uses Windows GUI subsystem (2) without console window flash'

    # Verify embedded Mochi Cat 32x32 icon layer matches canonical ICO pixel-for-pixel
    Add-Type -AssemblyName System.Drawing
    [byte[]]$icoBytes = [IO.File]::ReadAllBytes($iconPath)
    $icoCount = [BitConverter]::ToUInt16($icoBytes, 4)
    $entry32 = $null
    for ($i = 0; $i -lt $icoCount; $i++) {
        $off = 6 + ($i * 16)
        $w = if ($icoBytes[$off] -eq 0) { 256 } else { [int]$icoBytes[$off] }
        if ($w -eq 32) { $entry32 = $off; break }
    }
    Assert-True ($null -ne $entry32) 'Canonical ICO contains 32x32 layer'
    $len32 = [BitConverter]::ToUInt32($icoBytes, $entry32 + 8)
    $data32 = [BitConverter]::ToUInt32($icoBytes, $entry32 + 12)
    [byte[]]$canon32 = New-Object byte[] $len32
    [Array]::Copy($icoBytes, [int]$data32, $canon32, 0, [int]$len32)

    $assocIcon = [Drawing.Icon]::ExtractAssociatedIcon($exeOutputPath)
    $canonStream = New-Object IO.MemoryStream(, $canon32)
    try {
        $embBmp = $assocIcon.ToBitmap()
        $canBmp = New-Object Drawing.Bitmap($canonStream)
        try {
            Assert-Equal $canBmp.Width $embBmp.Width 'GUI embedded icon width matches canonical 32px'
            Assert-Equal $canBmp.Height $embBmp.Height 'GUI embedded icon height matches canonical 32px'
            for ($y = 0; $y -lt $canBmp.Height; $y++) {
                for ($x = 0; $x -lt $canBmp.Width; $x++) {
                    if ($canBmp.GetPixel($x, $y).ToArgb() -ne $embBmp.GetPixel($x, $y).ToArgb()) {
                        throw "GUI embedded icon mismatch at pixel ($x,$y)"
                    }
                }
            }
            $script:assertions++
        } finally {
            $embBmp.Dispose()
            $canBmp.Dispose()
        }
    } finally {
        $assocIcon.Dispose()
        $canonStream.Dispose()
    }

    # Verify embedded Mochi Cat PNG resource and execute full STA WPF visual & theme checks
    $wpfDir = Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'WPF'
    Add-Type -Path (Join-Path $wpfDir 'WindowsBase.dll')
    Add-Type -Path (Join-Path $wpfDir 'PresentationCore.dll')
    Add-Type -Path (Join-Path $wpfDir 'PresentationFramework.dll')

    $asmBytes = [IO.File]::ReadAllBytes($exeOutputPath)
    $guiAsm = [Reflection.Assembly]::Load($asmBytes)

    $resStream = $guiAsm.GetManifestResourceStream('netboost-mochi-cat.png')
    Assert-True ($null -ne $resStream) 'GUI assembly embeds canonical netboost-mochi-cat.png manifest resource'
    $ms = New-Object IO.MemoryStream
    try {
        $resStream.CopyTo($ms)
        $embeddedPngHash = [BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash($ms.ToArray())).Replace('-', '')
        $diskPngHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $pngPath).Hash
        Assert-Equal $diskPngHash $embeddedPngHash 'Embedded Mochi Cat PNG resource matches canonical artwork SHA-256'
    } finally {
        $ms.Dispose()
        $resStream.Dispose()
    }

    # Verify Sakura Light & Dark Theme palettes and WCAG contrast
    $themePaletteType = $guiAsm.GetType('NetBoostGui.ThemePalette')
    $themeModeType = $guiAsm.GetType('NetBoostGui.ThemeMode')
    $lightEnum = [Enum]::Parse($themeModeType, 'SakuraLight')
    $darkEnum = [Enum]::Parse($themeModeType, 'SakuraDark')

    $lightPal = $themePaletteType.GetMethod('GetPalette').Invoke($null, @($lightEnum))
    $darkPal = $themePaletteType.GetMethod('GetPalette').Invoke($null, @($darkEnum))

    $lightLum = [double]$themePaletteType.GetMethod('GetRelativeLuminance').Invoke($null, @($lightPal.CardMid))
    $darkLum = [double]$themePaletteType.GetMethod('GetRelativeLuminance').Invoke($null, @($darkPal.CardMid))
    Assert-True ($lightLum -gt 0.85) 'Sakura Light clay card surface has high daylight luminance'
    Assert-True ($darkLum -lt 0.08) 'Sakura Dark clay card surface has deep plum night luminance'

    # Sakura hue check: pink accent must dominate R over G, and B >= G (rose/blossom spectrum)
    Assert-True ($lightPal.AccentStart.R -gt $lightPal.AccentStart.B -and $lightPal.AccentStart.B -gt $lightPal.AccentStart.G) 'Sakura Light accent sits cleanly in sakura pink spectrum'
    Assert-True ($darkPal.AccentStart.R -gt $darkPal.AccentStart.B -and $darkPal.AccentStart.B -gt $darkPal.AccentStart.G) 'Sakura Dark accent sits cleanly in sakura pink spectrum'

    $lightContrast = [double]$themePaletteType.GetMethod('ComputeContrastRatio').Invoke($null, @($lightPal.TextPrimary, $lightPal.CardBottom))
    $darkContrast = [double]$themePaletteType.GetMethod('ComputeContrastRatio').Invoke($null, @($darkPal.TextPrimary, $darkPal.CardTop))
    Assert-True ($lightContrast -ge 7.0) "Sakura Light text contrast exceeds WCAG AAA ($lightContrast)"
    Assert-True ($darkContrast -ge 7.0) "Sakura Dark text contrast exceeds WCAG AAA ($darkContrast)"

    # Verify Dark Mode sakura button accent is soft / non-glaring while keeping readable contrast
    Assert-True ($darkPal.AccentStart.R -le 200) "Sakura Dark accent stays softly muted (R=$($darkPal.AccentStart.R))"
    $darkBtnContrast = [double]$themePaletteType.GetMethod('ComputeContrastRatio').Invoke($null, @($darkPal.AccentText, $darkPal.AccentEnd))
    Assert-True ($darkBtnContrast -ge 4.5) "Sakura Dark button label maintains >= 4.5:1 WCAG contrast ($darkBtnContrast)"

    # Verify strict confirmation token validation
    $clayControlsType = $guiAsm.GetType('NetBoostGui.ClayControls')
    $validCheck = $clayControlsType.GetMethod('IsConfirmationTokenValid')
    Assert-True ([bool]$validCheck.Invoke($null, @('CONFIRM', 'CONFIRM'))) 'Exact CONFIRM passes token validation'
    Assert-True (-not [bool]$validCheck.Invoke($null, @('CONFIRM', 'confirm'))) 'Lowercase confirm is strictly rejected'
    Assert-True (-not [bool]$validCheck.Invoke($null, @('APPLY', 'apply'))) 'Lowercase apply is strictly rejected'
    Assert-True ([bool]$validCheck.Invoke($null, @('APPLY', ' APPLY '))) 'Exact APPLY passes after trim'

    # Run STA WPF MainWindow instantiation, theme switching, VI/EN switching, page navigation & offscreen layout render
    $runWpfCheck = {
        param($TargetAsm, $AppRootPath)
        $themeModeType = $TargetAsm.GetType('NetBoostGui.ThemeMode')
        $langType = $TargetAsm.GetType('NetBoostGui.UiLanguage')
        $winType = $TargetAsm.GetType('NetBoostGui.MainWindow')

        $lightEnum = [Enum]::Parse($themeModeType, 'SakuraLight')
        $darkEnum = [Enum]::Parse($themeModeType, 'SakuraDark')
        $viLang = [Enum]::Parse($langType, 'VI')
        $enLang = [Enum]::Parse($langType, 'EN')

        $window = [Activator]::CreateInstance($winType, @($AppRootPath, $false, $lightEnum, $viLang))
        $window.PopulatePreviewTelemetry()

        foreach ($page in @('dashboard', 'network', 'cleanup', 'throttle', 'cs2', 'tools')) {
            $window.NavigateTo($page)
            if ($window.CurrentPage -cne $page) {
                throw "Page navigation mismatch: expected $page, got $($window.CurrentPage)"
            }
        }

        $window.SetTheme($darkEnum)
        if ($window.CurrentTheme.ToString() -cne 'SakuraDark') {
            throw 'Theme switch to SakuraDark did not persist on MainWindow.'
        }
        $window.SetLanguage($enLang)
        if ($window.CurrentLanguage.ToString() -cne 'EN') {
            throw 'Language switch to EN did not persist on MainWindow.'
        }

        $window.NavigateTo('dashboard')
        $root = $window.Content
        $root.Resources = $window.Resources
        $root.Measure([Windows.Size]::new(1280, 800))
        $root.Arrange([Windows.Rect]::new(0, 0, 1280, 800))
        $root.UpdateLayout()

        $rtb = [Windows.Media.Imaging.RenderTargetBitmap]::new(1280, 800, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
        $rtb.Render($root)
        $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new()
        $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
        $pngOut = [IO.MemoryStream]::new()
        try {
            $encoder.Save($pngOut)
            return [int]$pngOut.Length
        } finally {
            $pngOut.Dispose()
        }
    }

    if ([Threading.Thread]::CurrentThread.ApartmentState -eq [Threading.ApartmentState]::STA) {
        $staRenderedBytes = [int](& $runWpfCheck $guiAsm $repoRoot)
    } else {
        $rs = [Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
        $rs.ApartmentState = [Threading.ApartmentState]::STA
        $rs.ThreadOptions = [Management.Automation.Runspaces.PSThreadOptions]::ReuseThread
        $rs.Open()
        $psCmd = [PowerShell]::Create()
        $psCmd.Runspace = $rs
        try {
            $null = $psCmd.AddScript({
                param($AsmBytesArg, $AppRootArg, $ScriptText)
                $wpf = Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'WPF'
                Add-Type -Path (Join-Path $wpf 'WindowsBase.dll')
                Add-Type -Path (Join-Path $wpf 'PresentationCore.dll')
                Add-Type -Path (Join-Path $wpf 'PresentationFramework.dll')
                $loaded = [Reflection.Assembly]::Load($AsmBytesArg)
                $fn = [scriptblock]::Create($ScriptText)
                return (& $fn $loaded $AppRootArg)
            }).AddArgument($asmBytes).AddArgument($repoRoot).AddArgument($runWpfCheck.ToString())
            $staRenderedBytes = [int]($psCmd.Invoke() | Select-Object -Last 1)
            if ($psCmd.HadErrors) {
                throw $psCmd.Streams.Error[0].Exception
            }
        } finally {
            $psCmd.Dispose()
            $rs.Dispose()
        }
    }
    Assert-True ($staRenderedBytes -gt 20000) "WPF MainWindow rendered rich offscreen frame ($staRenderedBytes bytes)"
} finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}

[pscustomobject]@{
    ok = $true
    assertions = $script:assertions
    theme = 'SakuraLight + SakuraDark Claymorphism'
    subsystem = 2
    version = '1.3.0'
    systemChanges = $false
} | ConvertTo-Json -Depth 4
