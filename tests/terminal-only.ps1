#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$entrypoint = Join-Path $repoRoot 'src\powershell\NetBoost_Command_Center.ps1'
. $entrypoint --help | Out-Null
$ErrorActionPreference = 'Stop'
$script:assertions = 0
function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
    $script:assertions++
}

foreach ($path in @('src\web','src\backend','.pnpm-store','.playwright-cli','tests\backend-smoke.ps1','tests\package-manager-policy.ps1')) {
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $repoRoot $path))) "Removed component remains: $path"
}
foreach ($command in @('Start-NetBoostWebBackend','Start-NetBoostTcpBackend','Invoke-NetBoostApiRequest','Get-WebCleanupTargets','Start-WebCleanupJob')) {
    Assert-True ($null -eq (Get-Command $command -ErrorAction SilentlyContinue)) "HTTP-only function must not load: $command"
}
Assert-True ((Get-Command Get-CleanupTargetDefinitions).ScriptBlock.File -eq (Join-Path $repoRoot 'src\powershell\NetBoost.Cleanup.ps1')) 'Cleanup policies must load from the terminal core.'
$targets = @(Get-CleanupTargetDefinitions)
Assert-True ($targets.Count -eq 15) 'Terminal cleanup must retain all 15 supported targets.'
Assert-True (($targets | Where-Object id -eq 'windows-update-downloads').deepOnly) 'Windows Update cleanup must retain its advanced-only policy.'

foreach ($lang in @('en','vi')) {
    $help = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $entrypoint --lang $lang --help | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Help failed for $lang."
    Assert-True ($help.Contains('NetBoost Command Center v1.3.0')) 'Terminal help must identify the published application version.'
    Assert-True ($help -notmatch '--web|--port|47812|Web UI') 'Help must describe terminal commands only.'
    Assert-True ($help.Contains('--mole') -and $help.Contains('--win11debloat') -and $help.Contains('--dashboard')) 'Help must retain the existing tool and terminal dashboard commands.'
}
foreach ($arguments in @(@('--web'), @('-web'), @('--port','47812'), @('-port','47812'), @('--web','--mole'), @('--not-supported'))) {
    $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $entrypoint @arguments 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 2) "Unsupported arguments must exit 2 instead of opening the menu: $($arguments -join ' ')"
    Assert-True ($output -match 'Tham so khong duoc ho tro') 'Unsupported arguments must produce a clear message.'
}

$privatePath = 'C:\Users\Private\Documents\file.tmp'
& {
    foreach ($case in @(
        @('--status','--google'), @('--google','--status'), @('-AutoDns','--auto-dns'),
        @('--check-throttle','--revert-throttle'), @('--lang'), @('-lang','fr','--cloudflare'),
        @('--lang','--help'), @('--cs2-exe','-google'), @('--cs2-exe','x.exe','--google'),
        @('--lang','vi','--lang','en'), @('--cs2-exe','a.exe','--cs2-exe','b.exe','--cs2-plan'),
        @('--cs2-plan','--cs2-exe',''), @('--cs2-audit-profile',''), @('--lang','fr','--google')
    )) {
        $RawArgs = $case
        Assert-True ((Parse-Args).Mode -eq 'Invalid') "Conflicting actions or invalid option values must be rejected: $case"
    }
    $RawArgs = @('-AutoDns','-Lang','EN')
    Assert-True ((Parse-Args).Mode -eq 'AutoDns') 'The scheduled task must keep working with its original aliases.'
    $RawArgs = @('--lang','vi')
    Assert-True ((Parse-Args).Mode -eq 'Menu') 'Language-only launch must open the menu.'
}
foreach ($case in @(@('--status','--help'), @('--lang','--help'), @('--lang','vi','--lang','en'), @('--lang','fr','--google'), @('--cs2-plan','--cs2-exe',''))) {
    $null = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $entrypoint @case 2>&1
    Assert-True ($LASTEXITCODE -eq 2) "Invalid command must exit 2: $case"
}

# Verify the shipped source-bound probe independently of adapter mocks.
$loopback = Test-AvgLatency -Label 'loopback' -Target '127.0.0.1' -SourceAddress '127.0.0.1' -Count 1
Assert-True ($loopback.Count -eq 1 -and $loopback.Loss -eq 0) 'The IPv4 loopback echo must return an actual RTT, including zero milliseconds.'
& {
    $flags = @{ RoutesRead = 0; Sources = @(); Writes = @(); ReplaceAdapter = $false }
    function Ensure-Admin {}
    function Get-NetRoute {
        $flags.RoutesRead++
        [pscustomobject]@{ RouteMetric=1; InterfaceMetric=100; InterfaceIndex=1; State='Alive' }
        [pscustomobject]@{ RouteMetric=5; InterfaceMetric=5; InterfaceIndex=2; State='Alive' }
        [pscustomobject]@{ RouteMetric=0; InterfaceMetric=1; InterfaceIndex=3; State='Dead' }
    }
    function Get-NetAdapter {
        param($InterfaceIndex)
        $guid = if ($flags.ReplaceAdapter -and $flags.Sources.Count -ge 2) { 'replacement' } else { "fixture-$InterfaceIndex" }
        [pscustomobject]@{ Name="adapter $InterfaceIndex"; Status='Up'; InterfaceIndex=$InterfaceIndex; InterfaceGuid=$guid }
    }
    function Get-NetIPAddress {
        param($InterfaceIndex)
        Assert-True ($InterfaceIndex -eq 2) 'The lowest combined metric must select interface 2.'
        [pscustomobject]@{IPAddress='192.0.2.55'; SkipAsSource=$true}
        [pscustomobject]@{IPAddress='192.0.2.2'; SkipAsSource=$false}
    }
    function Get-CurrentDnsText { 'fixture' }
    function Test-AvgLatency {
        param($Label,$Target,$SourceAddress)
        $flags.Sources += $SourceAddress
        [pscustomobject]@{Average=if ($Label -eq 'Google') { 5 } else { 20 }}
    }
    function Set-DnsClientServerAddress { param($InterfaceIndex,$ServerAddresses) $flags.Writes += $InterfaceIndex }
    function Clear-DnsClientCache {}
    Invoke-AutoDns
    Assert-True (($flags.Sources -join ',') -eq '192.0.2.2,192.0.2.2') 'Both providers must be measured from the selected IPv4 source.'
    Assert-True ($flags.RoutesRead -eq 1 -and ($flags.Writes -join ',') -eq '2') 'DNS must be applied to the measured interface without a second route selection.'
    $flags.Sources = @()
    $flags.ReplaceAdapter = $true
    Invoke-AutoDns
    Assert-True ($flags.Writes.Count -eq 1 -and -not $script:LastDnsActionSucceeded) 'If an interface index is reused, leave the replacement adapter alone.'
}
& {
    # Multi-NIC fallback and mid-probe IPv4 / link loss checks.
    $scenario = @{ Mode = 'multi-nic'; RoutesRead = 0; Sources = @(); Writes = @() }
    function Ensure-Admin {}
    function Get-NetRoute {
        $scenario.RoutesRead++
        [pscustomobject]@{ RouteMetric=1; InterfaceMetric=5; InterfaceIndex=2; State='Alive' }
        [pscustomobject]@{ RouteMetric=5; InterfaceMetric=10; InterfaceIndex=1; State='Alive' }
    }
    function Get-NetAdapter {
        param($InterfaceIndex)
        $status = if ($scenario.Mode -eq 'disconnect' -and $scenario.Sources.Count -ge 2) { 'Disconnected' } else { 'Up' }
        [pscustomobject]@{ Name="adapter $InterfaceIndex"; Status=$status; InterfaceIndex=$InterfaceIndex; InterfaceGuid="guid-$InterfaceIndex" }
    }
    function Get-NetIPAddress {
        param($InterfaceIndex)
        if ($InterfaceIndex -eq 2) {
            return [pscustomobject]@{ IPAddress='192.0.2.20'; SkipAsSource=$true }
        }
        if ($scenario.Mode -eq 'ip-changed' -and $scenario.Sources.Count -ge 2) {
            return [pscustomobject]@{ IPAddress='192.0.2.99'; SkipAsSource=$false }
        }
        [pscustomobject]@{ IPAddress='192.0.2.1'; SkipAsSource=$false }
    }
    function Get-CurrentDnsText { 'DHCP/Auto' }
    function Test-AvgLatency {
        param($Label,$Target,$SourceAddress)
        $scenario.Sources += $SourceAddress
        [pscustomobject]@{ Average = if ($Label -eq 'Google') { 4 } else { 15 } }
    }
    function Set-DnsClientServerAddress { param($InterfaceIndex,$ServerAddresses) $scenario.Writes += $InterfaceIndex }
    function Clear-DnsClientCache {}

    Invoke-AutoDns
    Assert-True ($scenario.RoutesRead -eq 1 -and ($scenario.Sources -join ',') -eq '192.0.2.1,192.0.2.1') 'Auto DNS must skip route adapters without a preferred IPv4 source and probe the usable adapter.'
    Assert-True (($scenario.Writes -join ',') -eq '1' -and $script:LastDnsActionSucceeded) 'Auto DNS must apply DNS to the selected usable adapter.'

    foreach ($abortMode in @('ip-changed', 'disconnect')) {
        $scenario.Mode = $abortMode
        $scenario.Sources = @()
        $scenario.Writes = @()
        Invoke-AutoDns
        Assert-True ($scenario.Writes.Count -eq 0 -and -not $script:LastDnsActionSucceeded) "Auto DNS must abort without writing DNS on mid-probe $abortMode."
    }
}
& {
    # In-place language switching, error prefix localization, and Show-Menu error formatting.
    $captured = [Collections.Generic.List[string]]::new()
    function Write-Line { param([string]$Text, $Color) $captured.Add($Text) }
    function Ensure-Admin {}
    function Pause-Back {}
    function Flush-Dns { throw 'simulated flush error' }
    $script:DetailedCleanupLogs = $true
    Switch-UiLanguage
    Assert-True ($Language -eq 'EN' -and $T.Menu0 -eq 'Exit program' -and $script:DetailedCleanupLogs) 'Switch-UiLanguage must switch to EN in-place and preserve detailed cleanup flag.'
    $captured.Clear()
    Write-Status Error 'boom'
    Assert-True ($captured[0] -match '\[ERR\] boom') 'English mode must use [ERR] prefix instead of [LOI].'

    $menuChoices = [Collections.Generic.Queue[string]]::new()
    $menuChoices.Enqueue('7')
    $menuChoices.Enqueue('0')
    $captured.Clear()
    Show-Menu -InputReader { $menuChoices.Dequeue() }
    Assert-True (@($captured | Where-Object { $_ -like '*Operation failed: simulated flush error*' }).Count -eq 1) 'Menu exceptions must use ActionFailed rather than InvalidChoice.'

    Switch-UiLanguage
    Assert-True ($Language -eq 'VI' -and $T.Menu0 -eq 'Thoat chuong trinh') 'Switch-UiLanguage must toggle back to VI.'
    $captured.Clear()
    Write-Status Error 'boom'
    Assert-True ($captured[0] -match '\[LOI\] boom') 'Vietnamese mode must retain [LOI] prefix.'
    $script:DetailedCleanupLogs = $false
}
Assert-True ((Format-CleanupLogPath $privatePath) -eq '...\file.tmp') 'Default cleanup logs must keep parent paths private.'
. $entrypoint --detailed-cleanup-logs --help | Out-Null
$ErrorActionPreference = 'Stop'
Assert-True ((Format-CleanupLogPath $privatePath) -eq $privatePath) 'Detailed cleanup logs must be explicitly enabled from the CLI.'
. $entrypoint --help | Out-Null
$ErrorActionPreference = 'Stop'
Assert-True (-not $script:DetailedCleanupLogs) 'Default launch must reset detailed cleanup logging.'

$script:choices = [Collections.Generic.Queue[string]]::new()
foreach ($choice in @('17','18','19','0')) { $script:choices.Enqueue($choice) }
$script:moleOpened = 0; $script:debloatOpened = 0
function Ensure-Admin { }
function Start-Process { throw 'The terminal menu must not launch a browser or server.' }
Show-Menu -InputReader { $script:choices.Dequeue() } -MoleCenter { $script:moleOpened++ } -DebloatCenter { $script:debloatOpened++ }
Assert-True ($script:moleOpened -eq 1 -and $script:debloatOpened -eq 1) 'Mole and Win11Debloat must retain menu numbers 18 and 19.'
Assert-True (-not $T.ContainsKey('Menu17')) 'Removed Web entry 17 must not have a label.'

[pscustomobject]@{ok=$true;assertions=$script:assertions;mode='terminal-only';cleanupTargets=$targets.Count;legacyWebFlags='rejected';systemChanges=$false} | ConvertTo-Json
