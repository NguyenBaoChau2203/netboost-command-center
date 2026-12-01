#Requires -Version 5.1
$ErrorActionPreference='Stop'
$repo=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. (Join-Path $repo 'src\powershell\NetBoost_Command_Center.ps1') --help | Out-Null
$ErrorActionPreference='Stop'
$script:assertions=0
function Assert {param([bool]$Condition,[string]$Message) if(-not $Condition){throw $Message};$script:assertions++}
$script:lines=[Collections.Generic.List[string]]::new()
function Write-Line {param([string]$Text,$Color) $script:lines.Add($Text)}
function Write-UiHeader {param($Title,$Kind)}
function Ensure-Admin {}
$Language='EN'
$script:CleanupDisplayState=New-CleanupDisplayState -KeyReader {return [ConsoleKey]::Spacebar}
Write-CleanupEvent -Level DELETE_OK -Path 'D:\fixture\file1.tmp' -Message 'Deleted file'
Write-CleanupEvent -Level DELETE_OK -Path 'D:\fixture\file2.tmp' -Message 'Deleted file'
Assert (@($script:lines|Where-Object{$_ -match '\] DELETE_OK\b'}).Count -eq 0) 'Space must hide the current and remaining file output.'
Assert (@($script:lines|Where-Object{$_ -match 'hidden'}).Count -eq 1) 'Skipping file details must be acknowledged once.'
Write-CleanupEvent -Level ERROR -ItemEvent -Path 'D:\fixture\locked.tmp' -Message 'individual file failed'
Write-CleanupEvent -Level ERROR -Path 'D:\fixture' -Message 'important target failure'
Write-CleanupEvent -Level WARN -Message 'important warning'
Write-CleanupEvent -Level SUMMARY -Message 'FilesDeleted=2;SkippedOrFailedFiles=1'
Assert (@($script:lines|Where-Object{$_ -match 'individual file failed'}).Count -eq 0) 'Individual failure rows are part of the skipped details.'
Assert (@($script:lines|Where-Object{$_ -match 'important target failure|important warning'}).Count -eq 2) 'Target errors and warnings must remain visible.'
Assert (@($script:lines|Where-Object{$_ -match '\] SUMMARY\b.*SkippedOrFailedFiles=1'}).Count -eq 1) 'Final counts must remain visible after skipping.'

$script:lines.Clear();$script:keyCalls=0
$script:CleanupDisplayState=New-CleanupDisplayState -KeyReader {$script:keyCalls++;if($script:keyCalls -eq 1){return [ConsoleKey]::Enter};if($script:keyCalls -eq 2){return [ConsoleKey]::A};return [ConsoleKey]::Spacebar}
foreach($index in 1..4){Write-CleanupEvent -Level DELETE_OK -Path ('D:\fixture\'+$index+'.tmp') -Message 'Deleted file'}
Assert (@($script:lines|Where-Object{$_ -match '\] DELETE_OK\b'}).Count -eq 2) 'Keys other than Space must not hide details.'
Assert ($script:keyCalls -eq 3) 'After Space, item output must bypass key polling and formatting.'

$script:lines.Clear()
$script:CleanupDisplayState=New-CleanupDisplayState -KeyReader {throw 'No interactive console'}
Write-CleanupEvent -Level DELETE_OK -Path 'D:\fixture\a.tmp' -Message 'Deleted file'
Write-CleanupEvent -Level SUMMARY -Message 'normal completion'
Assert (@($script:lines|Where-Object{$_ -match '\] DELETE_OK\b'}).Count -eq 1) 'Unavailable console input must not fail or suppress cleanup.'
$script:CleanupDisplayState=$null
$script:lines.Clear()
Write-CleanupEvent -Level DELETE_OK -Path 'D:\fixture\default.tmp' -Message 'normal output'
Assert (@($script:lines|Where-Object{$_ -match '\] DELETE_OK\b'}).Count -eq 1) 'Standalone logging outside a cleanup run must retain existing behavior.'

$fixture=Join-Path $repo ('build\cleanup-display-'+[guid]::NewGuid().ToString('N'))
$first=Join-Path $fixture 'first';$second=Join-Path $fixture 'second';$third=Join-Path $fixture 'third'
$fileLock=$null
try {
    # Exercise the real recommended selection and its policies on disposable paths.
    & {
        $tempRoot = Join-Path $fixture 'recommended-temp'
        $windowsTemp = Join-Path $fixture 'windows-temp'
        $oldFolder = Join-Path $windowsTemp 'parent\child'
        $explorer = Join-Path $fixture 'explorer'
        $nested = Join-Path $explorer 'other'
        foreach ($directory in @($tempRoot, $oldFolder, $nested)) { [void][IO.Directory]::CreateDirectory($directory) }
        $oldFile = Join-Path $oldFolder 'old.tmp'
        [IO.File]::WriteAllText($oldFile, 'old')
        [IO.File]::SetLastWriteTimeUtc($oldFile, [datetime]::UtcNow.AddDays(-2))
        foreach ($name in @('recent-one.tmp', 'recent-two.tmp')) { [IO.File]::WriteAllText((Join-Path $tempRoot $name), 'recent') }
        foreach ($name in @('thumbcache_256.db', 'thumbcache_idx.db', 'iconcache_256.db', 'notes.txt')) {
            [IO.File]::WriteAllText((Join-Path $explorer $name), 'fixture')
        }
        $action = Get-CliCleanupActionDefinitions | Where-Object key -eq '4'
        $fixtureTargets = @(Get-CleanupTargetDefinitions | Where-Object { $action.targetIds -contains $_.id })
        foreach ($target in $fixtureTargets) {
            $target.paths = @()
            switch ($target.id) {
                'user-temp' { $target.paths = @($tempRoot) }
                'windows-temp' { $target.paths = @($windowsTemp) }
                'thumbnails' { $target.paths = @($explorer) }
                'delivery-optimization' { Assert ($target.action -eq 'delivery-optimization') 'The Windows-managed operation must use the injected stub.' }
                default { Assert ($target.action -eq 'filesystem') 'Only fixture filesystem operations may run in this test.' }
            }
        }
        function Get-CleanupTargetDefinitions { return $fixtureTargets }
        function Invoke-DeliveryOptimizationCleanup {}
        $eligible = (Get-Command Test-CleanupFileEligible).ScriptBlock
        $script:checks = 0
        function Test-CleanupFileEligible {
            param($FileInfo, $Root, $MinAgeMinutes, $IncludePatterns, $ExcludePathSegments)
            if ($Root -eq $tempRoot) {
                $script:checks++
                if ($script:checks -eq 1) { Start-Sleep -Milliseconds 1100 }
            }
            return (& $eligible @PSBoundParameters)
        }
        $script:lines.Clear()
        $result = Invoke-CliCleanupSelection -Choice '4'
        Assert ($result -eq 'completed') 'The real recommended menu action must finish.'
        Assert ($script:lines.Contains(($T.CleanTarget -f 1, 10, $fixtureTargets[0].label))) 'The first target must be numbered in the selected group.'
        Assert ($script:lines.Contains(($T.CleanRunEnd -f 10))) 'The group must have a visible end.'
        $scanStart = $T.CleanScan -f $fixtureTargets[0].label, 0, 0, 0, 0
        $tick = $T.CleanScan -f $fixtureTargets[0].label, 1, 1, 0, '*'
        Assert ($script:lines.Contains($scanStart) -and @($script:lines | Where-Object { $_ -like $tick }).Count -gt 0) 'A scan must report activity before it finds any eligible file.'
        Assert (@($script:lines | Where-Object { $_ -match 'target=user-temp .*FilesDeleted=0;.*FilesChecked=2;' }).Count -eq 1) 'An all-recent target must report examined files and zero deletions.'
        Assert (@(Get-ChildItem -LiteralPath $tempRoot -File).Count -eq 2) 'Recommended cleanup must preserve recent temp files.'
        Assert ([IO.Directory]::Exists($windowsTemp) -and -not [IO.Directory]::Exists((Join-Path $windowsTemp 'parent'))) 'Empty descendants must be removed child-first while preserving the target root.'
        Assert (@($script:lines | Where-Object { $_ -match 'target=windows-temp .*FilesDeleted=1;DirsDeleted=2;' }).Count -eq 1) 'Nested deletions must have exact summary counts.'
        Assert (@(Get-ChildItem -LiteralPath $explorer -Filter 'thumbcache_*.db').Count -eq 0) 'Thumbnail database files must be removed.'
        foreach ($name in @('iconcache_256.db', 'notes.txt', 'other')) {
            Assert (Test-Path -LiteralPath (Join-Path $explorer $name)) "Thumbnail cleanup must preserve $name."
        }
    }
    foreach($directory in @($first,$second,$third)){[void][IO.Directory]::CreateDirectory($directory);[IO.File]::WriteAllText((Join-Path $directory 'one.tmp'),'fixture');[IO.File]::WriteAllText((Join-Path $directory 'two.tmp'),'fixture')}
    $locked=Join-Path $first 'locked.tmp';[IO.File]::WriteAllText($locked,'fixture')
    [IO.File]::SetAttributes($locked, ([IO.File]::GetAttributes($locked) -bor [IO.FileAttributes]::ReadOnly))
    $fileLock=[IO.File]::Open($locked,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
    function Get-CleanupTargetDefinitions {
        return @(
            New-CleanupTargetDefinition -Id 'fixture-first' -Label 'First' -DisplayPath $first -Paths @($first) -Risk low -RequiresConfirmation $false
            New-CleanupTargetDefinition -Id 'fixture-second' -Label 'Second' -DisplayPath $second -Paths @($second) -Risk low -RequiresConfirmation $false
            New-CleanupTargetDefinition -Id 'fixture-third' -Label 'Third' -DisplayPath $third -Paths @($third) -Risk low -RequiresConfirmation $false
        )
    }
    $script:lines.Clear();$script:keyCalls=0
    Invoke-CleanupTargetSet -TargetIds @('fixture-first','fixture-second') -Deep $false -Confirmed $false -DisplayKeyReader {$script:keyCalls++;if($script:keyCalls -eq 2){return [ConsoleKey]::Spacebar};return $null}
    Assert (@(Get-ChildItem -LiteralPath $first -File).Count -eq 1 -and (Test-Path -LiteralPath $locked)) 'Space must preserve deletion behavior, including locked-file protection.'
    Assert (([IO.File]::GetAttributes($locked) -band [IO.FileAttributes]::ReadOnly) -ne 0) 'A surviving locked file must remain read-only.'
    Assert ($script:lines.Contains(($T.CleanGroupSummary -f 5,2,4,0,0,1,0,1))) 'A muted sharing violation counts as one target warning.'
    Assert (@(Get-ChildItem -LiteralPath $second -File).Count -eq 0) 'Cleanup must continue through later targets after Space.'
    Assert (@($script:lines|Where-Object{$_ -match '\] (DELETE_OK|DELETE_DIR|SKIP_LOCKED)\b'}).Count -eq 1) 'Space must suppress item rows across the whole target set.'
    Assert (@($script:lines|Where-Object{$_ -match '\] SUMMARY\b.*FilesDeleted=2;DirsDeleted=0;SkippedOrFailedFiles=1;'}).Count -eq 1) 'First target summary must count deleted and locked files accurately.'
    Assert (@($script:lines|Where-Object{$_ -match '\] SUMMARY\b.*FilesDeleted=2;DirsDeleted=0;SkippedOrFailedFiles=0;'}).Count -eq 1) 'Later target summaries must remain accurate and visible.'
    Assert ($null -eq $script:CleanupDisplayState) 'Display state must be cleared after a cleanup run.'
    $script:lines.Clear()
    Invoke-CleanupTargetSet -TargetIds @('fixture-third') -Deep $false -Confirmed $false -DisplayKeyReader {return $null}
    Assert (@($script:lines|Where-Object{$_ -match '\] DELETE_OK\b'}).Count -eq 2) 'The next cleanup must display details again without restarting NetBoost.'
    $sentinel=New-CleanupDisplayState -KeyReader {return $null};$script:CleanupDisplayState=$sentinel
    $thrown=$false
    try {Invoke-CleanupTargetSet -TargetIds @('fixture-third') -Deep $false -Confirmed $false -OnTargetStart {throw 'Injected target failure'} -DisplayKeyReader {return [ConsoleKey]::Spacebar}}catch{$thrown=$_.Exception.Message -eq 'Injected target failure'}
    Assert ($thrown -and [object]::ReferenceEquals($sentinel,$script:CleanupDisplayState)) 'Exceptions must propagate while restoring the previous display state.'
    $script:CleanupDisplayState=$null
    $script:lines.Clear()
    Invoke-CleanupTargetSet -TargetIds @('fixture-third') -Deep $false -Confirmed $false
    Assert (@($script:lines|Where-Object{$_ -match '\[SUMMARY\]'}).Count -ge 1) 'The default console reader must complete safely in a redirected test host.'

    # Unreadable subfolder (ACL deny) and ReadOnly empty directory handling.
    $aclRoot = Join-Path $fixture 'acl-root'
    $deniedDir = Join-Path $aclRoot 'denied'
    $roEmpty = Join-Path $aclRoot 'ro-empty'
    $readableDir = Join-Path $aclRoot 'readable'
    foreach ($dir in @($deniedDir, $roEmpty, $readableDir)) { [void][IO.Directory]::CreateDirectory($dir) }
    $secretFile = Join-Path $deniedDir 'secret.tmp'
    [IO.File]::WriteAllText($secretFile, 'keep')
    [IO.File]::WriteAllText((Join-Path $readableDir 'gone.tmp'), 'delete')
    [IO.File]::SetAttributes($roEmpty, ([IO.File]::GetAttributes($roEmpty) -bor [IO.FileAttributes]::ReadOnly))
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    & icacls.exe $deniedDir /deny "${me}:(OI)(CI)(R)" /Q | Out-Null
    try {
        $script:lines.Clear()
        Remove-FolderContents -Path $aclRoot -Label 'AclProbe' -TargetId 'acl-probe'
        Assert (-not (Test-Path -LiteralPath (Join-Path $readableDir 'gone.tmp'))) 'Readable sibling files must still be cleaned when another folder is unreadable.'
        Assert (-not [IO.Directory]::Exists($roEmpty)) 'ReadOnly empty directories must be deleted cleanly.'
        Assert (@($script:lines | Where-Object { $_ -match '\] WARN\b.*target=acl-probe' }).Count -ge 1) 'Unreadable subfolder must emit a visible warning.'
        Assert (@($script:lines | Where-Object { $_ -match '\] SUMMARY\b.*target=acl-probe .*FilesDeleted=1;DirsDeleted=2;SkippedOrFailedFiles=0;SkippedOrFailedDirs=1;' }).Count -eq 1) 'Summary must count unreadable subfolder without false directory failures.'
        Assert (@($script:lines | Where-Object { $_ -match ([regex]::Escape($T.CleanFilesChecked) + ': 1|' + [regex]::Escape($T.CleanFilesPreserved) + ': 0') }).Count -ge 2) 'Human-readable summary must display checked and kept counts.'
    } finally {
        & icacls.exe $deniedDir /remove:d $me /Q | Out-Null
        if (Test-Path -LiteralPath $roEmpty) {
            [IO.File]::SetAttributes($roEmpty, ([IO.File]::GetAttributes($roEmpty) -band (-bnot [IO.FileAttributes]::ReadOnly)))
        }
    }
    Assert (Test-Path -LiteralPath $secretFile) 'Unreadable folder contents must remain untouched.'

    # Verify the production deletion boundary independently of the eligibility mocks.
    $boundaryRoot = Join-Path $fixture 'boundary'
    $sibling = Join-Path $fixture 'boundary-sibling'
    foreach ($dir in @($boundaryRoot, $sibling)) { [void][IO.Directory]::CreateDirectory($dir) }
    $old = Join-Path $boundaryRoot 'eligible.tmp'
    $recent = Join-Path $boundaryRoot 'recent.tmp'
    $outside = Join-Path $sibling 'sibling.tmp'
    foreach ($file in @($old, $recent, $outside)) { [IO.File]::WriteAllText($file, 'fixture') }
    [IO.File]::SetLastWriteTimeUtc($old, [datetime]::UtcNow.AddDays(-2))
    [IO.File]::SetAttributes($old, [IO.FileAttributes]::ReadOnly)
    $linked = Join-Path $boundaryRoot 'linked'
    $null = New-Item -ItemType Junction -Path $linked -Target $sibling
    try {
        $guard = [NetBoost.CleanupDirectory]::new($boundaryRoot)
        try {
            Assert (-not $guard.RemoveEntry($outside, $false, [datetime]::MaxValue)) 'Reject a sibling with the same path prefix.'
            Assert (-not $guard.RemoveEntry($boundaryRoot, $true, [datetime]::MaxValue)) 'Preserve the selected root.'
            Assert (-not $guard.RemoveEntry((Join-Path $linked 'sibling.tmp'), $false, [datetime]::MaxValue)) 'Preserve entries reached through a directory junction.'
            Assert (-not $guard.RemoveEntry($recent, $false, [datetime]::UtcNow.AddDays(-1))) 'Check retention on the opened file.'
        } finally { $guard.Dispose() }
        $nonEmpty = Join-Path $boundaryRoot 'non-empty'
        [void][IO.Directory]::CreateDirectory($nonEmpty)
        [IO.File]::WriteAllText((Join-Path $nonEmpty 'keep.tmp'), 'recent')
        [IO.File]::SetAttributes($nonEmpty, ([IO.File]::GetAttributes($nonEmpty) -bor [IO.FileAttributes]::ReadOnly))
        $guard = [NetBoost.CleanupDirectory]::new($boundaryRoot)
        try {
            $errorCode = 0
            try { [void]$guard.RemoveEntry($nonEmpty, $true, [datetime]::MaxValue) }
            catch { $errorCode = $_.Exception.GetBaseException().HResult -band 0xffff }
            Assert ($errorCode -eq 145 -and ([IO.File]::GetAttributes($nonEmpty) -band [IO.FileAttributes]::ReadOnly)) 'A non-empty directory must retain its read-only flag after a refused deletion.'
        } finally { $guard.Dispose() }
        Remove-FolderContents -Path $boundaryRoot -Label 'Boundary' -TargetId 'boundary' -MinAgeMinutes 1440
        Assert (-not [IO.File]::Exists($old) -and [IO.File]::Exists($recent) -and [IO.File]::Exists($outside)) 'The production scan must delete the old read-only file and preserve recent and sibling files.'
    } finally { [IO.Directory]::Delete($linked) }

    # Disappearing transient file mid-scan must not fail remaining files.
    & {
        $raceRoot = Join-Path $fixture 'race-root'
        [void][IO.Directory]::CreateDirectory($raceRoot)
        foreach ($name in @('a.tmp', 'b.tmp', 'c.tmp')) { [IO.File]::WriteAllText((Join-Path $raceRoot $name), 'x') }
        $firstRaceFile = Get-ChildItem -LiteralPath $raceRoot -File | Select-Object -First 1
        [IO.File]::SetAttributes($firstRaceFile.FullName, ([IO.File]::GetAttributes($firstRaceFile.FullName) -bor [IO.FileAttributes]::ReadOnly))
        $origEligible = (Get-Command Test-CleanupFileEligible).ScriptBlock
        $script:raceTriggered = $false
        function Test-CleanupFileEligible {
            param($FileInfo, $Root, $MinAgeMinutes, $IncludePatterns, $ExcludePathSegments)
            $res = & $origEligible @PSBoundParameters
            if ($res -and -not $script:raceTriggered -and ($FileInfo.Attributes -band [IO.FileAttributes]::ReadOnly) -ne 0) {
                $script:raceTriggered = $true
                [IO.File]::SetAttributes($FileInfo.FullName, [IO.FileAttributes]::Normal)
                [IO.File]::Delete($FileInfo.FullName)
            }
            return $res
        }
        $script:lines.Clear()
        Remove-FolderContents -Path $raceRoot -Label 'RaceProbe' -TargetId 'race-probe'
        Assert (@(Get-ChildItem -LiteralPath $raceRoot -File).Count -eq 0) 'Remaining files must still be removed after a transient file disappears.'
        Assert (@($script:lines | Where-Object { $_ -match '\] SUMMARY\b.*target=race-probe .*FilesDeleted=2;DirsDeleted=0;SkippedOrFailedFiles=0;' }).Count -eq 1) 'Transient file disappearing before deletion must not count as a failure.'
    }

    # Private default logging must redact parent paths even inside locked/error exception messages.
    $privRoot = Join-Path $fixture 'private-secret-parent'
    $privSub = Join-Path $privRoot 'masked-inner-dir'
    [void][IO.Directory]::CreateDirectory($privSub)
    $privLocked = Join-Path $privSub 'locked-secret.tmp'
    [IO.File]::WriteAllText($privLocked, 'locked')
    $prevDetailed = $script:DetailedCleanupLogs
    $privLock = [IO.File]::Open($privLocked, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
    try {
        $script:DetailedCleanupLogs = $false
        $script:lines.Clear()
        Remove-FolderContents -Path $privRoot -Label 'PrivProbe' -TargetId 'priv-probe'
        $skipLines = @($script:lines | Where-Object { $_ -match '\] SKIP_LOCKED\b.*target=priv-probe' })
        Assert ($skipLines.Count -eq 1) 'Locked file must emit SKIP_LOCKED.'
        Assert ($skipLines[0] -notlike '*private-secret-parent*' -and $skipLines[0] -notlike '*masked-inner-dir*') 'Default cleanup logs must mask parent directory names inside exception messages.'
    } finally {
        $privLock.Dispose()
        $script:DetailedCleanupLogs = $prevDetailed
    }

    # Delivery Optimization error must warn without aborting later targets in the run.
    & {
        function Get-CleanupTargetDefinitions {
            return @(
                New-CleanupTargetDefinition -Id 'delivery-optimization' -Label 'Delivery Optimization cache' -DisplayPath 'Windows Delivery Optimization cache' -Paths @() -Risk low -RequiresConfirmation $false -Action 'delivery-optimization'
                New-CleanupTargetDefinition -Id 'fixture-third' -Label 'Third' -DisplayPath $third -Paths @($third) -Risk low -RequiresConfirmation $false
            )
        }
        function Delete-DeliveryOptimizationCache { throw 'Simulated DO failure' }
        [IO.File]::WriteAllText((Join-Path $third 'after-do.tmp'), 'fixture')
        $script:lines.Clear()
        Invoke-CleanupTargetSet -TargetIds @('delivery-optimization', 'fixture-third') -Deep $false -Confirmed $false
        Assert (@($script:lines | Where-Object { $_ -match 'Simulated DO failure' }).Count -ge 1) 'Delivery Optimization failure must emit a warning.'
        Assert (-not (Test-Path -LiteralPath (Join-Path $third 'after-do.tmp'))) 'Cleanup must continue to later targets after Delivery Optimization fails.'
        Assert ($script:lines.Contains(($T.CleanGroupSummary -f 1,1,1,0,0,0,0,1))) 'A Delivery Optimization failure counts even when no file deletion fails.'
        foreach ($Language in @('VI', 'EN')) {
            Initialize-UiText
            $script:lines.Clear()
            Invoke-CleanupTargetSet -TargetIds @('delivery-optimization', 'fixture-third') -Deep $false -Confirmed $false -OnTargetStart {
                param($target)
                Write-CleanupEvent -Level WARN -TargetId $target.id -Message 'First warning'
                Write-CleanupEvent -Level ERROR -TargetId $target.id -ItemEvent -Message 'Second warning'
            } -DisplayKeyReader { [ConsoleKey]::Spacebar }
            $suffix = if ($Language -eq 'VI') { 'muc co canh bao: 2' } else { 'targets with warnings: 2' }
            Assert (@($script:lines | Where-Object { $_.EndsWith($suffix) }).Count -eq 1) 'Count each affected target once in the localized group summary.'
        }
    }
} finally {
    if($fileLock){$fileLock.Dispose()}
    $script:CleanupDisplayState=$null
    $buildPrefix=[IO.Path]::GetFullPath((Join-Path $repo 'build')).TrimEnd('\')+'\'
    if(-not [IO.Path]::GetFullPath($fixture).StartsWith($buildPrefix,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($fixture) -notmatch '^cleanup-display-[a-f0-9]{32}$'){throw 'Unsafe fixture cleanup path'}
    if(Test-Path -LiteralPath $fixture){Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction Stop}
}
@{ok=$true;assertions=$script:assertions;recommendedCleanup='verified';systemCleanupPerformed=$false}|ConvertTo-Json
