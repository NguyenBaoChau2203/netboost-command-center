#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. (Join-Path $repoRoot 'src\powershell\NetBoost.NetworkThrottle.ps1')
$fixtureRoot = Join-Path $repoRoot ('build\throttle-durability-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($fixtureRoot)
$results = [Collections.Generic.List[object]]::new()
function New-TestState { return @{ NetworkThrottlingIndex=10; SystemResponsiveness=20; AutoTuningLevel='Normal'; RSS='Enabled'; NonBestEffortLimit=$null; DODownloadMode=$null; LinkSpeed='1 Gbps' } }
function Check { param([string]$Name,[scriptblock]$Action) try { & $Action; $results.Add(@{name=$Name;ok=$true}) } catch { $results.Add(@{name=$Name;ok=$false;error=$_.Exception.Message}) } }
function Require { param([bool]$Condition,[string]$Message) if(-not $Condition){ throw $Message } }
try {
    Check 'restore without baseline refuses to reset unknown configuration' {
        $state=New-TestState;$state.NetworkThrottlingIndex=50;$state.SystemResponsiveness=40;$state.NonBestEffortLimit=20
        $result=Restore-NetworkThrottle -StateOverride $state -BackupFilePath (Join-Path $fixtureRoot 'missing-baseline.json')
        Require (-not $result.Success -and $state.NetworkThrottlingIndex -eq 50 -and $state.SystemResponsiveness -eq 40 -and $state.NonBestEffortLimit -eq 20) 'Restore without a backup must not apply guessed Windows defaults.'
    }
    Check 'network optimize preserves existing QoS voice policy' {
        $state=New-TestState;$state.NonBestEffortLimit=20
        $status=Get-NetworkThrottleStatus -StateOverride $state
        Require (($status.Items|Where-Object Id -eq 'qos-limit').Status -eq 'Optimal') 'A valid QoS reservation ceiling is not evidence of a fixed bandwidth loss.'
        $result=Optimize-NetworkThrottle -StateOverride $state -BackupFilePath (Join-Path $fixtureRoot 'qos.json')
        Require ($result.Success -and $state.NonBestEffortLimit -eq 20) 'Network optimize must not disable existing QoS guarantees used by voice/media.'
    }
    Check 'reject typed-invalid and unknown backups before any change' {
        foreach($badValue in @('Unknown',@('Enabled','Disabled'))) {
            $state = New-TestState
            $state.RSS = $badValue
            $path = Join-Path $fixtureRoot ('invalid-' + [guid]::NewGuid().ToString('N') + '.json')
            [IO.File]::WriteAllText($path,(@{Timestamp=(Get-Date -Format o);Restored=$false;State=$state}|ConvertTo-Json -Depth 5))
            Require (-not (Test-NetworkThrottleBackupFile $path).Valid) 'Malformed RSS must not be accepted as a restorable baseline.'
        }
    }
    Check 'only settings changed by this cycle are restorable, including after a retry' {
        $state = New-TestState
        $path = Join-Path $fixtureRoot 'ownership.json'
        $apply = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        $saved = Test-NetworkThrottleBackupFile $path
        Require ($apply.Success -and $saved.Valid -and $saved.Parsed.ChangedSettings.Count -eq 3) 'Only three original values required a change.'
        $state.NonBestEffortLimit = 35
        $state.RSS = 'Disabled'
        $state.SystemResponsiveness = 41
        $conflict = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require (-not $conflict.Success -and $state.SystemResponsiveness -eq 41) 'An external edit to a managed setting must survive restore.'
        Require ($state.NonBestEffortLimit -eq 35 -and $state.RSS -eq 'Disabled') 'QoS and originally optimal settings must survive restore.'
        Require (-not (Test-NetworkThrottleBackupFile $path).Restored) 'A partial restore must keep the backup active.'
        $state.SystemResponsiveness = 10
        $retry = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($retry.Success -and $state.SystemResponsiveness -eq 20) 'A retry must finish the pending restore.'
        $finished = [IO.File]::ReadAllText($path)
        $state.SystemResponsiveness = 40
        $repeat = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($repeat.Success -and $repeat.AlreadyRestored -and $state.SystemResponsiveness -eq 40) 'A completed restore must be a no-op.'
        Require ([IO.File]::ReadAllText($path) -ceq $finished) 'Repeated restore must leave completion metadata intact.'
    }
    Check 'legacy baseline without a lifecycle flag restores managed values and preserves QoS' {
        $state = New-TestState
        $path = Join-Path $fixtureRoot 'legacy.json'
        Write-NetBoostJsonFile $path @{State=$state.Clone()}
        $state.SystemResponsiveness = 10
        $state.NonBestEffortLimit = 35
        $result = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($result.Success -and $state.SystemResponsiveness -eq 20 -and $state.NonBestEffortLimit -eq 35) 'Legacy baselines must never authorize QoS writes.'
        Require ((Test-NetworkThrottleBackupFile $path).Restored) 'Legacy baselines must gain the completion flag.'
    }
    Check 'interrupted writes are reconciled before restoring and concurrent changes cannot start' {
        $state = New-TestState
        $path = Join-Path $fixtureRoot 'pending.json'
        $journal = @{State=$state.Clone(); Restored=$false; ChangedSettings=@(); PendingSetting='SystemResponsiveness'}
        Write-NetBoostJsonFile $path $journal
        $state.SystemResponsiveness = 10
        $lock = [IO.File]::Open("$path.lock", 'OpenOrCreate', 'ReadWrite', 'None')
        try {
            $blocked = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
            Require (-not $blocked.Success -and $state.SystemResponsiveness -eq 10) 'A concurrent caller must leave the active operation alone.'
        } finally { $lock.Dispose() }
        $restored = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($restored.Success -and $state.SystemResponsiveness -eq 20) 'A write that reached Windows before interruption must be recoverable.'
        $journal.ChangedSettings = @('NonBestEffortLimit')
        $journal.PendingSetting = $null
        Write-NetBoostJsonFile $path $journal
        Require (-not (Test-NetworkThrottleBackupFile $path).Valid) 'A journal cannot grant ownership of diagnostic-only settings.'
    }
    Check 'unknown live state blocks optimize' {
        $state=New-TestState; $state.AutoTuningLevel='Unknown'
        $result=Optimize-NetworkThrottle -StateOverride $state -BackupFilePath (Join-Path $fixtureRoot 'unknown.json')
        Require (-not $result.Success -and $state.NetworkThrottlingIndex -eq 10) 'Unknown original TCP state must not authorize an irreversible apply.'
    }
    Check 'repeat optimize rejects an incomplete live snapshot before touching settings or the active backup' {
        foreach ($key in @('RSS', 'AutoTuningLevel')) {
            $path = Join-Path $fixtureRoot "retry-$key.json"
            $state = New-TestState
            Require (Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path).Success 'Initial optimize failed.'
            $saved = [Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
            $known = $state[$key]
            $state[$key] = 'Unknown'
            $state.SystemResponsiveness = 41
            $retry = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
            Require (-not $retry.Success -and $state[$key] -eq 'Unknown' -and $state.SystemResponsiveness -eq 41) 'Retry changed live settings despite an incomplete snapshot.'
            Require ($saved -ceq [Convert]::ToBase64String([IO.File]::ReadAllBytes($path))) 'Retry changed the active backup.'
            $state[$key] = $known
            $state.SystemResponsiveness = 10
            $restore = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
            Require ($restore.Success -and $state.SystemResponsiveness -eq 20 -and $state.NetworkThrottlingIndex -eq 10) 'Original baseline must remain restorable.'
        }
    }
    Check 'completion persistence failure is reported and baseline stays valid' {
        $state=New-TestState; $path=Join-Path $fixtureRoot 'locked.json'
        $null=Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        $original=[IO.File]::ReadAllText($path)
        $lock=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        try {
            $result=Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
            Require (-not $result.Success) 'Failed backup bookkeeping must be visible to the user.'
            Require ($original -ceq [IO.File]::ReadAllText($path)) 'Locked baseline must not be truncated.'
        } finally { $lock.Dispose() }
    }
    Check 'dry-run optimize has no file or state mutation' {
        $state=New-TestState; $path=Join-Path $fixtureRoot 'dry-optimize.json'
        $null=Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path -ApplyChanges $false
        Require ($state.NetworkThrottlingIndex -eq 10 -and -not (Test-Path -LiteralPath $path)) 'ApplyChanges=false must not write backup or alter overrides.'
    }
    Check 'dry-run restore does not consume baseline' {
        $state=New-TestState; $path=Join-Path $fixtureRoot 'dry-restore.json'
        $null=Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        $original=[IO.File]::ReadAllText($path)
        $null=Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path -ApplyChanges $false
        Require ($state.NetworkThrottlingIndex -eq [uint32]::MaxValue -and $original -ceq [IO.File]::ReadAllText($path)) 'Dry restore must not change settings or mark baseline completed.'
    }
    Check 'legacy v1.2.0 backup with signed -1 NetworkThrottlingIndex is normalized and restorable' {
        $state = New-TestState
        $state.NetworkThrottlingIndex = -1
        $path = Join-Path $fixtureRoot 'v120-signed-nti.json'
        Write-NetBoostJsonFile $path @{ Timestamp = (Get-Date -Format 'o'); Restored = $false; State = $state.Clone() }
        $validation = Test-NetworkThrottleBackupFile -Path $path
        Require ($validation.Valid -and $validation.Parsed.State.NetworkThrottlingIndex -eq [uint32]::MaxValue) 'Legacy -1 NetworkThrottlingIndex must normalize to 4294967295.'
        $live = New-TestState
        $live.NetworkThrottlingIndex = [uint32]::MaxValue
        $live.SystemResponsiveness = 10
        $res = Restore-NetworkThrottle -StateOverride $live -BackupFilePath $path
        Require ($res.Success -and $live.NetworkThrottlingIndex -eq [uint32]::MaxValue -and $live.SystemResponsiveness -eq 20) 'Restore from v1.2.0 backup must preserve original 0xFFFFFFFF and restore modified keys.'
        Require ((Test-NetworkThrottleBackupFile -Path $path).Restored) 'Restored legacy v1.2.0 backup must be marked Restored.'
    }
    Check 're-optimize captures newly modified untouched setting before applying and restores it' {
        $state = New-TestState
        $path = Join-Path $fixtureRoot 'reopt-untouched.json'
        $opt1 = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($opt1.Success) 'First optimize must succeed.'
        $state.RSS = 'Disabled'
        $opt2 = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($opt2.Success -and $state.RSS -eq 'Enabled') 'Re-optimize must re-apply optimal RSS.'
        $res = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($res.Success -and $state.RSS -eq 'Disabled' -and $state.SystemResponsiveness -eq 20) 'Restore must revert both original settings and newly modified settings captured on re-optimize.'
    }
    Check 'optimize on already-optimal state after drift captures new value before applying' {
        $state = @{ NetworkThrottlingIndex=[uint32]::MaxValue; SystemResponsiveness=10; AutoTuningLevel='Normal'; RSS='Enabled'; NonBestEffortLimit=$null; DODownloadMode=0; LinkSpeed='1 Gbps' }
        $path = Join-Path $fixtureRoot 'optimal-drift.json'
        $null = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        $state.SystemResponsiveness = 20
        $null = Optimize-NetworkThrottle -StateOverride $state -BackupFilePath $path
        $res = Restore-NetworkThrottle -StateOverride $state -BackupFilePath $path
        Require ($res.Success -and $state.SystemResponsiveness -eq 20) 'Drifted value captured on second optimize must be restored accurately.'
    }
    Check 'link speed warning recognizes 10 and 100 Mbps without false positive on 1100 Mbps' {
        foreach ($case in @(
            @{ Speed='10 Mbps'; Expected='Warning' },
            @{ Speed='100 Mbps'; Expected='Warning' },
            @{ Speed='1100 Mbps'; Expected='Optimal' },
            @{ Speed='2.5 Gbps'; Expected='Optimal' }
        )) {
            $state = New-TestState; $state.LinkSpeed = $case.Speed
            $item = (Get-NetworkThrottleStatus -StateOverride $state).Items | Where-Object Id -eq 'link-speed'
            Require ($item.Status -eq $case.Expected) "LinkSpeed '$($case.Speed)' expected '$($case.Expected)' but got '$($item.Status)'."
        }
    }
} finally {
    $resolved=[IO.Path]::GetFullPath($fixtureRoot)
    if(-not $resolved.StartsWith($repoRoot+'\build\throttle-durability-',[StringComparison]::OrdinalIgnoreCase)){throw 'Unsafe test cleanup path'}
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
$failed=@($results|Where-Object{-not $_.ok}).Count
@{ok=($failed -eq 0);checks=$results.Count;failed=$failed;results=@($results)}|ConvertTo-Json -Depth 6
if($failed){exit 1}
