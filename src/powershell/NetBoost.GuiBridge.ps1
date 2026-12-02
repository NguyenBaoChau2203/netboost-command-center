#Requires -Version 5.1
<#
.SYNOPSIS
    Structured JSON & live progress bridge for the NetBoost WPF desktop GUI.
.DESCRIPTION
    Sources the canonical NetBoost PowerShell engine so safety guards, backups,
    cleanup retention policies, network throttling diagnostics, CS2 preparation,
    and optional tool managers stay single-source-of-truth with zero duplication.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet(
        'dashboard',
        'dns-status',
        'dns-auto',
        'dns-google',
        'dns-cloudflare',
        'dns-reset',
        'dns-flush',
        'task-install',
        'task-remove',
        'cleanup-catalog',
        'cleanup-run',
        'throttle-status',
        'throttle-optimize',
        'throttle-restore',
        'cs2-status',
        'cs2-plan',
        'cs2-optimize',
        'cs2-restore',
        'cs2-priority-plan',
        'cs2-priority-apply',
        'cs2-priority-restore',
        'cs2-nip-audit',
        'tools-status',
        'winutil-launch',
        'mole-action',
        'debloat-action'
    )]
    [string]$Action,

    [ValidateSet('VI', 'EN')]
    [string]$Lang = 'VI',

    [string]$CleanupChoice = '',

    [switch]$Confirmed,

    [switch]$DetailedCleanupLogs,

    [string]$Cs2Exe = '',

    [string]$NipPath = '',

    [string]$ToolSubAction = ''
)

$ErrorActionPreference = 'Stop'

try {
    $utf8NoBom = [Text.UTF8Encoding]::new($false)
    [Console]::OutputEncoding = $utf8NoBom
    [Console]::InputEncoding = $utf8NoBom
} catch {}

$script:GuiJsonPrefix = '__NETBOOST_GUI_JSON__:'
$script:GuiProgressPrefix = '__NETBOOST_PROGRESS__:'

function Emit-GuiProgress {
    param(
        [string]$Phase,
        [int]$Percent,
        [string]$Text
    )

    $payload = [pscustomobject]@{
        phase = $Phase
        percent = [Math]::Min(100, [Math]::Max(0, $Percent))
        text = $Text
    }
    [Console]::Out.WriteLine($script:GuiProgressPrefix + ($payload | ConvertTo-Json -Compress))
}

function Write-GuiResult {
    param([Parameter(Mandatory = $true)]$Payload)

    [Console]::Out.WriteLine($script:GuiJsonPrefix + ($Payload | ConvertTo-Json -Depth 10 -Compress))
}

# Load all core NetBoost functions in-process without running the CLI menu or touching host settings.
$coreEntrypoint = Join-Path $PSScriptRoot 'NetBoost_Command_Center.ps1'
if (-not (Test-Path -LiteralPath $coreEntrypoint -PathType Leaf)) {
    Write-GuiResult ([pscustomobject]@{
        Ok = $false
        Action = $Action
        ErrorCode = 'ERROR'
        Message = "Missing NetBoost core entrypoint: $coreEntrypoint"
    })
    exit 1
}

. $coreEntrypoint --lang $Lang --help 6>$null | Out-Null
$ErrorActionPreference = 'Stop'
$script:DetailedCleanupLogs = [bool]$DetailedCleanupLogs

# Never invoke nested runas processes from inside the bridge; instead return a clear typed code
# so the GUI can prompt the user to elevate cleanly via the launcher/desktop shell.
function Ensure-Admin {
    if (-not (Is-Admin)) {
        throw 'NETBOOST_ADMIN_REQUIRED: Administrator privileges are required for this operation.'
    }
}

function Assert-GuiConfirmed {
    param([string]$TokenHint = 'y')

    if (-not $Confirmed) {
        throw "CONFIRMATION_REQUIRED: Explicit confirmation ($TokenHint) is required for this operation."
    }
}

function Get-GuiDashboardSnapshot {
    $adapter = Get-GameAdapter -RequireIpv4Source
    if (-not $adapter) {
        $adapter = Get-GameAdapter
    }

    $adapterName = if ($adapter) { [string]$adapter.Name } else { '' }
    $adapterStatus = if ($adapter) { [string]$adapter.Status } else { 'Offline' }
    $interfaceIndex = if ($adapter) { [int]$adapter.InterfaceIndex } else { -1 }
    $ipv4Source = if ($adapter) { [string](Get-PreferredIpv4SourceAddress -InterfaceIndex $adapter.InterfaceIndex) } else { '' }
    $dnsText = if ($adapter) { [string](Get-CurrentDnsText -InterfaceIndex $adapter.InterfaceIndex) } else { 'Unknown' }
    $taskStatus = [string](Get-TaskStatusText)

    return [pscustomobject]@{
        Ok = $true
        Action = $Action
        AppName = $AppName
        AppVersion = $AppVersion
        Language = $Language
        IsAdmin = [bool](Is-Admin)
        ComputerName = $env:COMPUTERNAME
        AdapterFound = [bool]($null -ne $adapter)
        AdapterName = $adapterName
        AdapterStatus = $adapterStatus
        InterfaceIndex = $interfaceIndex
        Ipv4Source = $ipv4Source
        DnsText = $dnsText
        TaskName = $TaskName
        TaskStatus = $taskStatus
        WindowsVersion = [string][Environment]::OSVersion.Version
        PowerShellVersion = [string]$PSVersionTable.PSVersion
        Timestamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    }
}

function Get-GuiThrottleSnapshot {
    $status = Get-NetworkThrottleStatus
    $ui = Get-NetBoostNetworkThrottleText
    $backupPath = Get-NetworkThrottleDefaultBackupPath
    $backupCheck = Test-NetworkThrottleBackupFile -Path $backupPath

    $titleMap = @{
        'network-throttling-index' = $ui.ItemNti
        'system-responsiveness' = $ui.ItemResp
        'tcp-autotuning' = $ui.ItemTcpTune
        'receive-side-scaling' = $ui.ItemRss
        'qos-limit' = $ui.ItemQos
        'delivery-optimization' = $ui.ItemDo
        'link-speed' = $ui.ItemLinkSpeed
    }
    $descMap = @{
        'network-throttling-index' = $ui.ItemNtiDesc
        'system-responsiveness' = $ui.ItemRespDesc
        'tcp-autotuning' = $ui.ItemTcpTuneDesc
        'receive-side-scaling' = $ui.ItemRssDesc
        'qos-limit' = $ui.ItemQosDesc
        'delivery-optimization' = $ui.ItemDoDesc
        'link-speed' = $ui.ItemLinkDesc
    }

    $items = @()
    foreach ($item in @($status.Items)) {
        $items += [pscustomobject]@{
            Id = [string]$item.Id
            Name = if ($titleMap.ContainsKey($item.Id)) { [string]$titleMap[$item.Id] } else { [string]$item.Name }
            Description = if ($descMap.ContainsKey($item.Id)) { [string]$descMap[$item.Id] } else { '' }
            Status = [string]$item.Status
            DisplayVal = [string]$item.DisplayVal
            OptimalVal = [string]$item.OptimalVal
            DefaultVal = if ($null -eq $item.DefaultVal) { 'Not configured' } else { [string]$item.DefaultVal }
        }
    }

    $totalCount = $items.Count
    $issueCount = [int]$status.IssuesCount
    $optimalCount = [Math]::Max(0, $totalCount - $issueCount)

    return [pscustomobject]@{
        Ok = $true
        Action = $Action
        TotalCount = $totalCount
        OptimalCount = $optimalCount
        IssueCount = $issueCount
        HardwareNotice = $ui.HardwareNotice
        SummaryText = if ($issueCount -eq 0) { $ui.SummaryHealthy } else { ($ui.SummaryIssues -f $issueCount) }
        HasBackup = [bool](Test-Path -LiteralPath $backupPath -PathType Leaf)
        BackupValid = [bool]$backupCheck.Valid
        BackupRestored = [bool]($backupCheck.PSObject.Properties['Restored'] -and $backupCheck.Restored)
        BackupPath = $backupPath
        Items = $items
    }
}

try {
    switch ($Action) {
        'dashboard' {
            Emit-GuiProgress 'dashboard' 30 $T.UiLoadingDash
            $snap = Get-GuiDashboardSnapshot
            Emit-GuiProgress 'dashboard' 100 $T.UiLoadingDash
            Write-GuiResult $snap
            exit 0
        }

        'dns-status' {
            Emit-GuiProgress 'dns' 40 $T.UiResolvingAdapter
            $snap = Get-GuiDashboardSnapshot
            Emit-GuiProgress 'dns' 100 $T.DnsStatusHead
            Write-GuiResult $snap
            exit 0
        }

        'dns-auto' {
            Ensure-Admin
            Emit-GuiProgress 'dns-auto' 12 $T.UiResolvingAdapter
            $script:LastDnsActionSucceeded = $false

            $adapter = Get-GameAdapter -RequireIpv4Source
            if (-not $adapter) {
                throw $T.NoAdapter
            }
            $source = Get-PreferredIpv4SourceAddress -InterfaceIndex $adapter.InterfaceIndex
            if (-not $source) {
                throw $T.NoProbeAddress
            }

            Emit-GuiProgress 'dns-auto' 35 'Probing Google DNS (8.8.8.8)...'
            $google = Test-AvgLatency -Label 'Google' -Target $Providers.Google.Primary -SourceAddress $source

            Emit-GuiProgress 'dns-auto' 65 'Probing Cloudflare DNS (1.1.1.1)...'
            $cloudflare = Test-AvgLatency -Label 'Cloudflare' -Target $Providers.Cloudflare.Primary -SourceAddress $source

            if (-not (Test-AutoDnsAdapterUnchanged -Adapter $adapter -SourceAddress ([string]$source))) {
                throw $T.AdapterChanged
            }

            if ([double]::IsPositiveInfinity($google.Average) -and [double]::IsPositiveInfinity($cloudflare.Average)) {
                throw $T.PingFailBoth
            }

            Emit-GuiProgress 'dns-auto' 85 ($T.UiApplyingDns -f $adapter.Name)
            $winner = 'Tie'
            $msg = ''
            if ($google.Average -lt $cloudflare.Average) {
                $winner = 'Google'
                $msg = ($T.DnsWin -f 'Google', $google.Average, $cloudflare.Average)
                Set-DnsProvider -ProviderName Google -Adapter $adapter -SourceAddress ([string]$source)
            } elseif ($cloudflare.Average -lt $google.Average) {
                $winner = 'Cloudflare'
                $msg = ($T.DnsWin -f 'Cloudflare', $cloudflare.Average, $google.Average)
                Set-DnsProvider -ProviderName Cloudflare -Adapter $adapter -SourceAddress ([string]$source)
            } else {
                $script:LastDnsActionSucceeded = $true
                $msg = ($T.DnsTie -f $google.Average)
            }

            Emit-GuiProgress 'dns-auto' 100 $msg
            $snap = Get-GuiDashboardSnapshot
            Write-GuiResult ([pscustomobject]@{
                Ok = [bool]$script:LastDnsActionSucceeded
                Action = $Action
                Succeeded = [bool]$script:LastDnsActionSucceeded
                Winner = $winner
                Message = $msg
                GoogleAvgMs = if ([double]::IsPositiveInfinity($google.Average)) { -1 } else { [double]$google.Average }
                GoogleMinMs = if ([double]::IsPositiveInfinity($google.Min)) { -1 } else { [double]$google.Min }
                GoogleLoss = [int]$google.Loss
                CloudflareAvgMs = if ([double]::IsPositiveInfinity($cloudflare.Average)) { -1 } else { [double]$cloudflare.Average }
                CloudflareMinMs = if ([double]::IsPositiveInfinity($cloudflare.Min)) { -1 } else { [double]$cloudflare.Min }
                CloudflareLoss = [int]$cloudflare.Loss
                Dashboard = $snap
            })
            exit 0
        }

        { $_ -in @('dns-google', 'dns-cloudflare', 'dns-reset', 'dns-flush', 'task-install', 'task-remove') } {
            Ensure-Admin
            Emit-GuiProgress $Action 35 $Action
            $succeeded = $true
            switch ($Action) {
                'dns-google' {
                    Set-DnsProvider -ProviderName Google
                    $succeeded = [bool]$script:LastDnsActionSucceeded
                }
                'dns-cloudflare' {
                    Set-DnsProvider -ProviderName Cloudflare
                    $succeeded = [bool]$script:LastDnsActionSucceeded
                }
                'dns-reset' {
                    Reset-DnsToAuto
                    $succeeded = [bool]$script:LastDnsActionSucceeded
                }
                'dns-flush' {
                    Flush-Dns
                }
                'task-install' {
                    Install-AutoDnsTask
                }
                'task-remove' {
                    Remove-AutoDnsTask
                }
            }
            Emit-GuiProgress $Action 100 'Done'
            $snap = Get-GuiDashboardSnapshot
            Write-GuiResult ([pscustomobject]@{
                Ok = $succeeded
                Action = $Action
                Succeeded = $succeeded
                Dashboard = $snap
            })
            if (-not $succeeded) { exit 1 }
            exit 0
        }

        'cleanup-catalog' {
            $actions = @(Get-CliCleanupActionDefinitions)
            $targets = @(Get-CleanupTargetDefinitions)
            $catalog = @()
            foreach ($actDef in $actions) {
                $targetList = @()
                foreach ($tid in @($actDef.targetIds)) {
                    $t = $targets | Where-Object { $_.id -eq $tid } | Select-Object -First 1
                    if ($null -ne $t) {
                        $targetList += [pscustomobject]@{
                            Id = [string]$t.id
                            Label = [string]$t.label
                            DisplayPath = Format-CleanupLogPath -Path ([string]$t.path)
                        }
                    }
                }
                $catalog += [pscustomobject]@{
                    Key = [string]$actDef.key
                    Section = [string]$actDef.section
                    Label = [string]$actDef.label
                    Description = [string]$actDef.description
                    Deep = [bool]$actDef.deep
                    Confirmation = [string]$actDef.confirmation
                    Risk = [string]$actDef.risk
                    Retention = [string]$actDef.retention
                    Targets = $targetList
                }
            }
            Write-GuiResult ([pscustomobject]@{
                Ok = $true
                Action = $Action
                DetailedCleanupLogs = [bool]$script:DetailedCleanupLogs
                Actions = $catalog
            })
            exit 0
        }

        'cleanup-run' {
            $actDef = Get-CliCleanupActionDefinitions | Where-Object { $_.key -eq $CleanupChoice } | Select-Object -First 1
            if ($null -eq $actDef) {
                throw "Invalid CleanupChoice '$CleanupChoice'. Valid values are 1..9."
            }
            if ($actDef.confirmation -in @('y', 'CONFIRM')) {
                Assert-GuiConfirmed $actDef.confirmation
            }
            Ensure-Admin

            Emit-GuiProgress 'cleanup' 10 $actDef.label
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $stats = [pscustomobject]@{
                FilesChecked = 0
                DirsChecked = 0
                FilesDeleted = 0
                DirsDeleted = 0
                FilesPreserved = 0
                FilesFailed = 0
                DirsFailed = 0
                WarnedTargets = 0
            }
            $prevWriteEvent = (Get-Command Write-CleanupEvent).ScriptBlock
            try {
                $onStart = {
                    param($t, $idx, $tot)
                    $pct = [int][Math]::Round((($idx - 1) / [double][Math]::Max(1, $tot)) * 80) + 10
                    Emit-GuiProgress 'cleanup' $pct ("[{0}/{1}] {2}" -f $idx, $tot, $t.label)
                }.GetNewClosure()

                # Intercept SUMMARY events from Write-CleanupEvent to capture exact cleanup totals cleanly
                function Write-CleanupEvent {
                    param(
                        [ValidateSet('INFO', 'DELETE_OK', 'DELETE_DIR', 'SKIP_LOCKED', 'WARN', 'ERROR', 'SUMMARY')]
                        [string]$Level,
                        [string]$TargetId = '',
                        [string]$TargetLabel = '',
                        [string]$Path = '',
                        [Nullable[int64]]$Bytes = $null,
                        [string]$Message = '',
                        [switch]$ItemEvent
                    )
                    if ($Level -eq 'SUMMARY' -and $Message -match 'FilesDeleted=(\d+);DirsDeleted=(\d+);SkippedOrFailedFiles=(\d+);SkippedOrFailedDirs=(\d+);FilesChecked=(\d+);DirsChecked=(\d+);ElapsedMs=\d+;PreservedFiles=(\d+)') {
                        $stats.FilesDeleted += [int64]$Matches[1]
                        $stats.DirsDeleted += [int64]$Matches[2]
                        $stats.FilesFailed += [int64]$Matches[3]
                        $stats.DirsFailed += [int64]$Matches[4]
                        $stats.FilesChecked += [int64]$Matches[5]
                        $stats.DirsChecked += [int64]$Matches[6]
                        $stats.FilesPreserved += [int64]$Matches[7]
                    }
                    & $prevWriteEvent -Level $Level -TargetId $TargetId -TargetLabel $TargetLabel -Path $Path -Bytes $Bytes -Message $Message -ItemEvent:$ItemEvent
                }

                Invoke-CleanupTargetSet -TargetIds ([string[]]$actDef.targetIds) -Deep ([bool]$actDef.deep) -Confirmed ([bool]$Confirmed) -OnTargetStart $onStart | Out-Null
            } finally {
                if ($null -ne $prevWriteEvent) {
                    Set-Item -Path 'Function:\Write-CleanupEvent' -Value $prevWriteEvent
                }
                $sw.Stop()
            }

            Emit-GuiProgress 'cleanup' 100 $actDef.label
            Write-GuiResult ([pscustomobject]@{
                Ok = $true
                Action = $Action
                CleanupChoice = $CleanupChoice
                Label = [string]$actDef.label
                TargetCount = @($actDef.targetIds).Count
                FilesChecked = $stats.FilesChecked
                DirsChecked = $stats.DirsChecked
                FilesDeleted = $stats.FilesDeleted
                DirsDeleted = $stats.DirsDeleted
                FilesPreserved = $stats.FilesPreserved
                FilesFailed = $stats.FilesFailed
                DirsFailed = $stats.DirsFailed
                ElapsedSeconds = [Math]::Round($sw.Elapsed.TotalSeconds, 2)
            })
            exit 0
        }

        'throttle-status' {
            $ui = Get-NetBoostNetworkThrottleText
            Emit-GuiProgress 'throttle' 40 $ui.ScanningStatus
            $snap = Get-GuiThrottleSnapshot
            Emit-GuiProgress 'throttle' 100 $ui.ScanningStatus
            Write-GuiResult $snap
            exit 0
        }

        'throttle-optimize' {
            Ensure-Admin
            $ui = Get-NetBoostNetworkThrottleText
            Emit-GuiProgress 'throttle' 35 $ui.OptimizingStatus
            $res = Optimize-NetworkThrottle
            Emit-GuiProgress 'throttle' 85 $ui.ScanningStatus
            $snap = Get-GuiThrottleSnapshot
            Emit-GuiProgress 'throttle' 100 $ui.OptimizingStatus
            Write-GuiResult ([pscustomobject]@{
                Ok = [bool]$res.Success
                Action = $Action
                Result = $res
                Status = $snap
                Message = if ($res.Success) { ($ui.OptSuccess -f $res.BackupPath) } else { ($ui.OptFailed -f ($res.Errors -join '; ')) }
            })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'throttle-restore' {
            Ensure-Admin
            $ui = Get-NetBoostNetworkThrottleText
            Emit-GuiProgress 'throttle' 35 $ui.RestoringStatus
            $res = Restore-NetworkThrottle
            Emit-GuiProgress 'throttle' 85 $ui.ScanningStatus
            $snap = Get-GuiThrottleSnapshot
            Emit-GuiProgress 'throttle' 100 $ui.RestoringStatus
            $msg = if ($res.Success) {
                if ($res.AlreadyRestored) { $ui.AlreadyRestored } else { ($ui.RestoreSuccess -f $res.BackupPath) }
            } else {
                ($ui.RestoreFailed -f ($res.Errors -join '; '))
            }
            Write-GuiResult ([pscustomobject]@{
                Ok = [bool]$res.Success
                Action = $Action
                Result = $res
                Status = $snap
                Message = $msg
            })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'cs2-status' {
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 35 $ui.BusyStatus
            try {
                $status = Get-NetBoostCS2Status -ExePath $Cs2Exe
                Emit-GuiProgress 'cs2' 100 $ui.BusyStatus
                Write-GuiResult ([pscustomobject]@{
                    Ok = $true
                    Action = $Action
                    Cs2Detected = $true
                    Status = $status
                    TipLines = @($ui.TipLines)
                    PriorityNotes = @($ui.PriorityNotes)
                })
                exit 0
            } catch {
                # Graceful hardware preview even if CS2 is not installed or path not specified
                $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
                $batteries = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
                $cpu = (Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1).Name
                Emit-GuiProgress 'cs2' 100 $ui.BusyStatus
                Write-GuiResult ([pscustomobject]@{
                    Ok = $true
                    Action = $Action
                    Cs2Detected = $false
                    Hint = $_.Exception.Message
                    Hardware = [pscustomobject]@{
                        Machine = $env:COMPUTERNAME
                        CPU = [string]$cpu
                        GPU = [string]($gpus.Name -join ', ')
                        DriverVersion = [string]($gpus | Where-Object Name -match 'NVIDIA' | Select-Object -First 1).DriverVersion
                        HasNvidia = (@($gpus | Where-Object Name -match 'NVIDIA').Count -gt 0)
                        ACPower = ($batteries.Count -eq 0 -or @($batteries | Where-Object { $_.BatteryStatus -in @(2, 3, 6, 7, 8, 9) }).Count -gt 0)
                    }
                    TipLines = @($ui.TipLines)
                    PriorityNotes = @($ui.PriorityNotes)
                })
                exit 0
            }
        }

        'cs2-plan' {
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 50 $ui.BusyPlan
            $plan = Get-NetBoostCS2Plan -ExePath $Cs2Exe
            Emit-GuiProgress 'cs2' 100 $ui.BusyPlan
            Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; Plan = $plan })
            exit 0
        }

        'cs2-priority-plan' {
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 50 $ui.BusyPriorityPlan
            $plan = Get-NetBoostCS2PriorityPlan -ExePath $Cs2Exe -IncludeDiscord
            Emit-GuiProgress 'cs2' 100 $ui.BusyPriorityPlan
            Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; Plan = $plan; PriorityNotes = @($ui.PriorityNotes) })
            exit 0
        }

        'cs2-optimize' {
            Assert-GuiConfirmed 'APPLY'
            Ensure-Admin
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 40 $ui.BusyApply
            $res = Invoke-NetBoostCS2Optimize -ExePath $Cs2Exe
            Emit-GuiProgress 'cs2' 100 $ui.BusyApply
            Write-GuiResult ([pscustomobject]@{ Ok = [bool]$res.Success; Action = $Action; Result = $res })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'cs2-restore' {
            Ensure-Admin
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 40 $ui.BusyRestore
            $res = Restore-NetBoostCS2All
            Emit-GuiProgress 'cs2' 100 $ui.BusyRestore
            Write-GuiResult ([pscustomobject]@{ Ok = [bool]$res.Success; Action = $Action; Result = $res })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'cs2-priority-apply' {
            Assert-GuiConfirmed 'APPLY'
            Ensure-Admin
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 40 $ui.BusyPriority
            $res = Set-NetBoostCS2ProcessPriority -ExePath $Cs2Exe -IncludeDiscord
            Emit-GuiProgress 'cs2' 100 $ui.BusyPriority
            Write-GuiResult ([pscustomobject]@{ Ok = [bool]$res.Success; Action = $Action; Result = $res })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'cs2-priority-restore' {
            Ensure-Admin
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 40 $ui.BusyPriorityRestore
            $res = Restore-NetBoostCS2Priority
            Emit-GuiProgress 'cs2' 100 $ui.BusyPriorityRestore
            Write-GuiResult ([pscustomobject]@{ Ok = [bool]$res.Success; Action = $Action; Result = $res })
            if (-not $res.Success) { exit 1 }
            exit 0
        }

        'cs2-nip-audit' {
            if ([string]::IsNullOrWhiteSpace($NipPath)) {
                throw 'NipPath is required.'
            }
            $ui = Get-NetBoostCS2Text
            Emit-GuiProgress 'cs2' 50 $ui.BusyAudit
            $audit = Get-NetBoostNipAudit -Path $NipPath
            Emit-GuiProgress 'cs2' 100 $ui.BusyAudit
            Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; Audit = $audit })
            exit 0
        }

        'tools-status' {
            $mole = Get-NetBoostMoleInstallation
            $debloat = Get-NetBoostDebloatInstallation
            Write-GuiResult ([pscustomobject]@{
                Ok = $true
                Action = $Action
                IsAdmin = [bool](Is-Admin)
                Mole = [pscustomobject]@{
                    Installed = [bool]$mole.Installed
                    Version = if ($mole.Version) { [string]$mole.Version } else { '' }
                    Root = [string]$mole.Root
                    Channel = [string]$mole.Channel
                }
                Win11Debloat = [pscustomobject]@{
                    Installed = [bool]$debloat.Installed
                    VersionText = if ($debloat.VersionText) { [string]$debloat.VersionText } else { '' }
                    Root = [string]$debloat.Root
                    Managed = [bool]$debloat.Managed
                    PreviewSupported = [bool]$debloat.PreviewSupported
                }
            })
            exit 0
        }

        'winutil-launch' {
            Assert-GuiConfirmed 'y'
            Ensure-Admin
            Emit-GuiProgress 'winutil' 50 $T.UiLaunchingWinUtil
            $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            Start-Process -FilePath $powerShellExe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; irm https://christitus.com/win | iex"' -Verb RunAs -ErrorAction Stop | Out-Null
            Emit-GuiProgress 'winutil' 100 $T.OpeningWinUtil
            Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; Message = $T.OpeningWinUtil })
            exit 0
        }

        'mole-action' {
            $sub = if ([string]::IsNullOrWhiteSpace($ToolSubAction)) { 'check' } else { $ToolSubAction.ToLowerInvariant() }
            $install = Get-NetBoostMoleInstallation
            $text = Get-NetBoostMoleText
            switch ($sub) {
                'check' {
                    Emit-GuiProgress 'mole' 45 $text.Checking
                    $release = Get-NetBoostMoleRelease
                    $updateAvailable = [bool](Test-NetBoostMoleUpdate -Installation $install -Release $release)
                    $instVer = if ($install.Version) { [string]$install.Version } else { '' }
                    $latVer = if ($release -and $release.Version) { [string]$release.Version } else { '' }
                    $versionUnknown = [bool]($install.Installed -and -not $install.Version)
                    $msg = if (-not $install.Installed) {
                        if ($Lang -eq 'EN') { "Not installed. Latest GitHub release: $latVer." } else { "Chua cai dat. Ban moi nhat tren GitHub: $latVer." }
                    } elseif ($versionUnknown) {
                        if ($Lang -eq 'EN') { "Latest release: $latVer (cannot read installed version)." } else { "Ban moi nhat: $latVer (khong doc duoc phien ban tren may)." }
                    } elseif ($updateAvailable) {
                        if ($Lang -eq 'EN') { "Update available: $latVer (installed: $instVer)." } else { "Co ban moi: $latVer (dang dung $instVer) - can cap nhat." }
                    } else {
                        if ($Lang -eq 'EN') { "Up to date ($instVer)." } else { "Dang o phien ban moi nhat ($instVer)." }
                    }
                    Emit-GuiProgress 'mole' 100 $msg
                    Write-GuiResult ([pscustomobject]@{
                        Ok = $true; Action = $Action; SubAction = $sub
                        Installed = [bool]$install.Installed
                        InstalledVersion = $instVer
                        LatestVersion = $latVer
                        UpdateAvailable = $updateAvailable
                        VersionUnknown = $versionUnknown
                        Root = [string]$install.Root
                        Message = $msg
                    })
                    exit 0
                }
                'manager' {
                    $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
                    $argLine = ('-NoProfile -ExecutionPolicy Bypass -File "{0}" --lang {1} --mole' -f $coreEntrypoint, $Lang.ToLowerInvariant())
                    Start-Process -FilePath $powerShellExe -ArgumentList $argLine -WorkingDirectory (Split-Path -Parent (Split-Path -Parent $coreEntrypoint)) -WindowStyle Normal | Out-Null
                    Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done })
                    exit 0
                }
                { $_ -in @('open', 'preview', 'analyze') } {
                    Emit-GuiProgress 'mole' 50 $text.OpenNotice
                    Invoke-NetBoostMoleAction -Action $sub -Installation $install -Release $null
                    Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; SubAction = $sub; Message = $text.OpenNotice })
                    exit 0
                }
                { $_ -in @('install', 'update', 'remove') } {
                    Assert-GuiConfirmed 'y'
                    Emit-GuiProgress 'mole' 30 $text.Checking
                    $release = if ($sub -eq 'remove') { $null } else { Get-NetBoostMoleRelease }
                    Emit-GuiProgress 'mole' 70 $text.Download
                    Invoke-NetBoostMoleAction -Action $sub -Installation $install -Release $release
                    $after = Get-NetBoostMoleInstallation
                    Emit-GuiProgress 'mole' 100 $text.Done
                    Write-GuiResult ([pscustomobject]@{
                        Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done
                        Installed = [bool]$after.Installed
                        Version = if ($after.Version) { [string]$after.Version } else { '' }
                        Root = [string]$after.Root
                    })
                    exit 0
                }
                default { throw "Unsupported Mole sub-action: $sub" }
            }
        }

        'debloat-action' {
            $sub = if ([string]::IsNullOrWhiteSpace($ToolSubAction)) { 'check' } else { $ToolSubAction.ToLowerInvariant() }
            $install = Get-NetBoostDebloatInstallation
            $text = Get-NetBoostDebloatText
            switch ($sub) {
                'check' {
                    Emit-GuiProgress 'debloat' 45 $text.Checking
                    $release = Get-NetBoostDebloatRelease
                    $updateAvailable = [bool](Test-NetBoostDebloatUpdate -Installation $install -Release $release)
                    $instVer = if ($install.VersionText) { [string]$install.VersionText } else { '' }
                    $latTag = if ($release -and $release.Tag) { [string]$release.Tag } else { '' }
                    $versionUnknown = [bool]($install.Installed -and -not $install.Version)
                    $msg = if (-not $install.Installed) {
                        if ($Lang -eq 'EN') { "Not installed. Latest GitHub release: $latTag." } else { "Chua cai dat. Ban moi nhat tren GitHub: $latTag." }
                    } elseif ($versionUnknown) {
                        if ($Lang -eq 'EN') { "Latest release: $latTag (cannot read installed version)." } else { "Ban moi nhat: $latTag (khong doc duoc phien ban tren may)." }
                    } elseif ($updateAvailable) {
                        if ($Lang -eq 'EN') { "Update available: $latTag (installed: $instVer)." } else { "Co ban moi: $latTag (dang dung $instVer) - can cap nhat." }
                    } else {
                        if ($Lang -eq 'EN') { "Up to date ($instVer)." } else { "Dang o phien ban moi nhat ($instVer)." }
                    }
                    Emit-GuiProgress 'debloat' 100 $msg
                    Write-GuiResult ([pscustomobject]@{
                        Ok = $true; Action = $Action; SubAction = $sub
                        Installed = [bool]$install.Installed
                        InstalledVersion = $instVer
                        LatestTag = $latTag
                        UpdateAvailable = $updateAvailable
                        VersionUnknown = $versionUnknown
                        Root = [string]$install.Root
                        Message = $msg
                    })
                    exit 0
                }
                'manager' {
                    $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
                    $argLine = ('-NoProfile -ExecutionPolicy Bypass -File "{0}" --lang {1} --win11debloat' -f $coreEntrypoint, $Lang.ToLowerInvariant())
                    Start-Process -FilePath $powerShellExe -ArgumentList $argLine -WorkingDirectory (Split-Path -Parent (Split-Path -Parent $coreEntrypoint)) -WindowStyle Normal | Out-Null
                    Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done })
                    exit 0
                }
                'preview' {
                    Emit-GuiProgress 'debloat' 50 $text.Preview
                    Invoke-NetBoostDebloatAction -Action 'preview' -Installation $install -Release $null
                    Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done })
                    exit 0
                }
                'open' {
                    Assert-GuiConfirmed 'y'
                    Emit-GuiProgress 'debloat' 50 $text.Open
                    Invoke-NetBoostDebloatAction -Action 'open' -Installation $install -Release $null
                    Write-GuiResult ([pscustomobject]@{ Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done })
                    exit 0
                }
                { $_ -in @('install', 'update', 'remove') } {
                    Assert-GuiConfirmed 'y'
                    Emit-GuiProgress 'debloat' 30 $text.Checking
                    $release = if ($sub -eq 'remove') { $null } else { Get-NetBoostDebloatRelease }
                    Emit-GuiProgress 'debloat' 70 $text.Downloading
                    Invoke-NetBoostDebloatAction -Action $sub -Installation $install -Release $release
                    $after = Get-NetBoostDebloatInstallation
                    Emit-GuiProgress 'debloat' 100 $text.Done
                    Write-GuiResult ([pscustomobject]@{
                        Ok = $true; Action = $Action; SubAction = $sub; Message = $text.Done
                        Installed = [bool]$after.Installed
                        VersionText = if ($after.VersionText) { [string]$after.VersionText } else { '' }
                        Root = [string]$after.Root
                    })
                    exit 0
                }
                default { throw "Unsupported Win11Debloat sub-action: $sub" }
            }
        }
    }
} catch {
    $msg = $_.Exception.Message
    $code = if ($msg -like 'NETBOOST_ADMIN_REQUIRED:*') {
        'ADMIN_REQUIRED'
    } elseif ($msg -like 'CONFIRMATION_REQUIRED:*') {
        'CONFIRMATION_REQUIRED'
    } else {
        'ERROR'
    }
    Write-GuiResult ([pscustomobject]@{
        Ok = $false
        Action = $Action
        ErrorCode = $code
        Message = $msg
    })
    exit 1
}
