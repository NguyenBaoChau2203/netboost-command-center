#Requires -Version 5.1
<#
.SYNOPSIS
    NetBoost Network Throttling Diagnostic and Optimization Module
.DESCRIPTION
    Audits and optimizes Windows settings that throttle, bottleneck, or degrade
    network bandwidth and latency, including Multimedia Network Throttling Index,
    System Responsiveness, TCP Window Auto-Tuning, RSS, QoS Reservable Bandwidth,
    and Windows Delivery Optimization P2P uploads.
#>

. (Join-Path $PSScriptRoot 'NetBoost.State.ps1')

function Get-NetBoostNetworkThrottleText {
    if ($Language -eq 'EN') {
        return @{
            Header           = "WINDOWS NETWORK THROTTLING DIAGNOSTIC & OPTIMIZER"
            SubHeader        = "Scans Windows settings that throttle or restrict network bandwidth"
            OptimalBadge     = "[OPTIMAL]"
            WarningBadge     = "[WARNING]"
            ThrottledBadge   = "[THROTTLED]"
            UnknownBadge     = "[INFO]"
            SummaryHealthy   = "All checked settings are running at optimal throughput."
            SummaryIssues    = "Found {0} setting(s) restricting network bandwidth or causing latency."
            MenuOptimize     = "1-Click Optimize all (apply maximum throughput settings + auto backup)"
            MenuRestore      = "Restore previous settings from backup"
            MenuRefresh      = "Rescan settings now"
            MenuBack         = "Back to main menu"
            PromptChoice     = "Enter choice [0-3]"
            OptSuccess       = "Successfully optimized network settings! Saved backup to: {0}"
            OptFailed        = "Failed to optimize network settings: {0}"
            RestoreSuccess   = "Successfully restored network settings from backup: {0}"
            RestoreFailed    = "Failed to restore network settings: {0}"
            AlreadyRestored  = "This backup has already been restored. Current settings were preserved."
            BackupSaved      = "Configuration backup saved to: {0}"
            ActionCancelled  = "Operation cancelled."
            ScanningStatus   = "Auditing Windows network throttling settings..."
            OptimizingStatus = "Applying network throughput optimizations..."
            RestoringStatus  = "Restoring network settings from backup..."
            HealthLabel      = "Throughput Health"
            HardwareNotice   = "Link Speed is hardware-dependent (check LAN cable or switch port if capped at 100 Mbps)."
            ItemNti          = "Multimedia Network Throttling (NetworkThrottlingIndex)"
            ItemNtiDesc      = "Default 10 throttles network packets during audio/video playback"
            ItemResp         = "System Responsiveness (SystemResponsiveness)"
            ItemRespDesc     = "Default 20 reserves 20% CPU for background tasks; values below 10 are treated by Windows as 20"
            ItemTcpTune      = "TCP Window Auto-Tuning Level"
            ItemTcpTuneDesc  = "Disabled/Restricted severely caps high-speed download throughput"
            ItemRss          = "Receive-Side Scaling (RSS)"
            ItemRssDesc      = "Distributes network packet processing across multiple CPU cores"
            ItemQos          = "QoS Reservable Bandwidth (NonBestEffortLimit)"
            ItemQosDesc      = "Limits reservable bandwidth for QoS-enabled apps (default does not reserve bandwidth without QoS requests)"
            ItemDo           = "Windows Delivery Optimization P2P (WUDO)"
            ItemDoDesc       = "Uploads Windows updates to other PCs on Internet, consuming upload bandwidth"
            ItemLinkSpeed    = "Primary Adapter Link Speed"
            ItemLinkDesc     = "Hardware connection speed negotiated with your router/switch"
        }
    }

    return @{
        Header           = "CHUAN DOAN & TOI UU BOP NGHEN BANG THONG WINDOWS"
        SubHeader        = "Quet cac thiet lap Windows dang lam giam hoac bop bang thong mang"
        OptimalBadge     = "[TOI UU]"
        WarningBadge     = "[CANH BAO]"
        ThrottledBadge   = "[BOP NGHEN]"
        UnknownBadge     = "[THONG TIN]"
        SummaryHealthy   = "Tat ca thiet lap mang dang o trang thai toi da bang thong."
        SummaryIssues    = "Phat hien {0} thiet lap dang lam han che bang thong hoac gay do tre."
        MenuOptimize     = "1-Click Toi uu tat ca (Ap dung muc toi da & tu dong sao luu)"
        MenuRestore      = "Khoi phuc thiet lap tu ban sao luu"
        MenuRefresh      = "Quet lai trang thai ngay bay gio"
        MenuBack         = "Quay lai menu chinh"
        PromptChoice     = "Nhap lua chon cua ban [0-3]"
        OptSuccess       = "Da toi uu thanh cong toan bo thiet lap mang! Sao luu tai: {0}"
        OptFailed        = "Khong the toi uu thiet lap mang: {0}"
        RestoreSuccess   = "Da khoi phuc thanh cong thiet lap tu ban sao luu: {0}"
        RestoreFailed    = "Khong the khoi phuc thiet lap mang: {0}"
        AlreadyRestored  = "Ban sao luu nay da duoc khoi phuc. Da giu nguyen cau hinh hien tai."
        BackupSaved      = "Da sao luu cau hinh hien tai vao: {0}"
        ActionCancelled  = "Da huy thao tac."
        ScanningStatus   = "Dang kiem tra cac thiet lap bop nghen bang thong..."
        OptimizingStatus = "Dang toi uu hoa bang thong mang Windows..."
        RestoringStatus  = "Dang khoi phuc cau hinh mang tu backup..."
        HealthLabel      = "Muc toi uu mang"
        HardwareNotice   = "Toc do link card mang phu thuoc phan cung (kiem tra day LAN neu chi nhan 100 Mbps)."
        ItemNti          = "Windows Multimedia Network Throttling (NetworkThrottlingIndex)"
        ItemNtiDesc      = "Mac dinh 10 bop goi tin mang khi dang phat am thanh/media"
        ItemResp         = "System Responsiveness (SystemResponsiveness)"
        ItemRespDesc     = "Mac dinh 20 giu 20% CPU cho tac vu nen; gia tri duoi 10 duoc Windows tu dong quy ve 20"
        ItemTcpTune      = "TCP Window Auto-Tuning Level"
        ItemTcpTuneDesc  = "Neu bi Disabled se bop bang thong download chi con vai chuc Mbps"
        ItemRss          = "Receive-Side Scaling (RSS)"
        ItemRssDesc      = "Phan bo xu ly goi tin mang tren tat ca cac nhan CPU"
        ItemQos          = "QoS Reservable Bandwidth (NonBestEffortLimit)"
        ItemQosDesc      = "Gioi han bang thong du phong cho cac ung dung QoS (mac dinh khong chiem giu khi khong co ung dung yeu cau)"
        ItemDo           = "Windows Delivery Optimization P2P (WUDO)"
        ItemDoDesc       = "Am tham upload ban cap nhat Windows ra Internet gay lag mang"
        ItemLinkSpeed    = "Toc do ket noi Card mang (Link Speed)"
        ItemLinkDesc     = "Toc do phan cung thuong luong voi Router/Switch"
    }
}

function Get-NetworkThrottleDefinitions {
    return @(
        [pscustomobject]@{
            Id          = 'network-throttling-index'
            StateKey    = 'NetworkThrottlingIndex'
            Name        = 'NetworkThrottlingIndex'
            OptimalVal  = [uint32]::MaxValue
            DefaultVal  = 10
            Type        = 'Registry'
            RegPath     = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
            RegName     = 'NetworkThrottlingIndex'
        },
        [pscustomobject]@{
            Id          = 'system-responsiveness'
            StateKey    = 'SystemResponsiveness'
            Name        = 'SystemResponsiveness'
            OptimalVal  = 10
            DefaultVal  = 20
            Type        = 'Registry'
            RegPath     = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
            RegName     = 'SystemResponsiveness'
        },
        [pscustomobject]@{
            Id          = 'tcp-autotuning'
            StateKey    = 'AutoTuningLevel'
            NetshOption = 'autotuninglevel'
            Name        = 'TCP AutoTuning'
            OptimalVal  = 'Normal'
            DefaultVal  = 'Normal'
            Type        = 'NetTcp'
        },
        [pscustomobject]@{
            Id          = 'receive-side-scaling'
            StateKey    = 'RSS'
            NetshOption = 'rss'
            Name        = 'RSS'
            OptimalVal  = 'Enabled'
            DefaultVal  = 'Enabled'
            Type        = 'NetTcp'
        },
        [pscustomobject]@{
            Id          = 'qos-limit'
            Name        = 'NonBestEffortLimit'
            OptimalVal  = 'Preserve existing QoS policy'
            DefaultVal  = $null
            Type        = 'Registry'
            RegPath     = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched'
            RegName     = 'NonBestEffortLimit'
        },
        [pscustomobject]@{
            Id          = 'delivery-optimization'
            StateKey    = 'DODownloadMode'
            Name        = 'DODownloadMode'
            OptimalVal  = 0
            DefaultVal  = $null
            Type        = 'Registry'
            RegPath     = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config'
            RegName     = 'DODownloadMode'
        },
        [pscustomobject]@{
            Id          = 'link-speed'
            Name        = 'LinkSpeed'
            OptimalVal  = '1 Gbps+'
            DefaultVal  = 'Auto'
            Type        = 'Adapter'
        }
    )
}

function Get-NetworkThrottleDefaultBackupPath {
    $baseDir = Join-Path $env:LOCALAPPDATA 'NetBoost'
    return (Join-Path $baseDir 'backup-network-throttle.json')
}

function Assert-NetworkThrottleState {
    param($State)

    $properties = if ($State -is [hashtable]) { $State.Keys } else { $State.PSObject.Properties.Name }
    $dwords = @('NetworkThrottlingIndex', 'SystemResponsiveness', 'NonBestEffortLimit', 'DODownloadMode')
    foreach ($key in ($dwords + @('AutoTuningLevel', 'RSS'))) {
        if ($key -notin $properties) { throw "Backup state is missing required property: $key" }
    }
    foreach ($key in $dwords) {
        $value = $State.$key
        if ($null -eq $value) { continue }
        if (($value -isnot [int] -and $value -isnot [long] -and $value -isnot [uint32]) -or
            [decimal]$value -lt [int]::MinValue -or [decimal]$value -gt [uint32]::MaxValue) {
            throw "Invalid DWORD in backup: $key"
        }
    }
    if ($State.AutoTuningLevel -isnot [string] -or $State.AutoTuningLevel -notin @('Disabled','HighlyRestricted','Restricted','Normal','Experimental')) {
        throw 'Original TCP auto-tuning level is not recoverable.'
    }
    if ($State.RSS -isnot [string] -or $State.RSS -notin @('Enabled','Disabled')) {
        throw 'Original RSS state is not recoverable.'
    }
}

function Test-NetworkThrottleBackupFile {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return @{ Valid = $false; Error = "File does not exist"; NotFound = $true }
    }

    try {
        $content = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
        if ([string]::IsNullOrWhiteSpace($content)) {
            return @{ Valid = $false; Error = "Backup file is empty" }
        }
        $parsed = $content | ConvertFrom-Json
        if (-not $parsed -or -not $parsed.State) {
            return @{ Valid = $false; Error = "Backup file is missing 'State' payload" }
        }
        $stateObj = $parsed.State
        Assert-NetworkThrottleState $stateObj
        foreach ($key in @('NetworkThrottlingIndex','SystemResponsiveness','NonBestEffortLimit','DODownloadMode')) {
            $value=$stateObj.$key
            if ($null -ne $value -and [long]$value -lt 0) {
                $stateObj.$key = ([int64]$value -band 4294967295L)
            }
        }
        if($parsed.PSObject.Properties.Name -contains 'Restored' -and $parsed.Restored -isnot [bool]) {
            return @{ Valid=$false; Error='Invalid backup lifecycle flag.' }
        }
        if ($parsed.PSObject.Properties['ChangedSettings'] -or $parsed.PSObject.Properties['PendingSetting']) {
            $owned = @(Get-NetworkThrottleDefinitions | Where-Object StateKey | Select-Object -ExpandProperty StateKey)
            if ($parsed.ChangedSettings -isnot [array] -or -not $parsed.PSObject.Properties['PendingSetting']) {
                throw 'Invalid network change journal.'
            }
            $seen = @{}
            foreach ($key in $parsed.ChangedSettings) {
                if ($key -isnot [string] -or $key -notin $owned -or $seen.ContainsKey($key)) { throw 'Invalid changed setting.' }
                $seen[$key] = $true
            }
            $pending = $parsed.PendingSetting
            if ($null -ne $pending -and ($pending -isnot [string] -or $pending -notin $owned -or $seen.ContainsKey($pending) -or $parsed.Restored)) {
                throw 'Invalid pending setting.'
            }
        }
        $isRestored = ($parsed.PSObject.Properties.Name -contains 'Restored' -and $parsed.Restored -eq $true)
        return @{ Valid = $true; Restored = $isRestored; Parsed = $parsed }
    } catch {
        return @{ Valid = $false; Error = $_.Exception.Message }
    }
}

function Remove-RegistryPropertySafely {
    param(
        [string]$LiteralPath,
        [string]$Name
    )

    try {
        Remove-ItemProperty -LiteralPath $LiteralPath -Name $Name -ErrorAction Stop
        return $null
    } catch {
        $cat = [string]$_.CategoryInfo.Category
        $msg = [string]$_.Exception.Message
        # If the property does not exist, removal is already achieved (idempotent)
        if ($cat -eq 'ObjectNotFound' -or
            $cat -eq 'ItemNotFound' -or
            $msg -match 'does not exist' -or
            $msg -match 'cannot be found' -or
            $msg -match 'Property .+ does not exist') {
            return $null
        }
        return "Restore $Name failed: $msg"
    }
}

function Get-LiveNetworkThrottleState {
    $state = @{
        NetworkThrottlingIndex = $null
        SystemResponsiveness   = $null
        AutoTuningLevel        = 'Unknown'
        RSS                    = 'Unknown'
        NonBestEffortLimit     = $null
        DODownloadMode         = $null
        LinkSpeed              = 'Unknown'
    }

    # 1. Multimedia Profile
    $mmPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    if (Test-Path -LiteralPath $mmPath) {
        try {
            $nti = Get-ItemPropertyValue -LiteralPath $mmPath -Name 'NetworkThrottlingIndex' -ErrorAction SilentlyContinue
            if ($null -ne $nti) { $state.NetworkThrottlingIndex = [int64]$nti -band 4294967295L }
        } catch {}
        try {
            $sr = Get-ItemPropertyValue -LiteralPath $mmPath -Name 'SystemResponsiveness' -ErrorAction SilentlyContinue
            if ($null -ne $sr) { $state.SystemResponsiveness = [int64]$sr -band 4294967295L }
        } catch {}
    }

    # 2. TCP Settings
    try {
        $tcp = Get-NetTCPSetting -SettingName 'Internet' -ErrorAction SilentlyContinue
        if ($tcp) {
            $state.AutoTuningLevel = [string]$tcp.AutoTuningLevelLocal
        }
    } catch {}

    # RSS from Get-NetOffloadGlobalSetting
    try {
        $offload = Get-NetOffloadGlobalSetting -ErrorAction SilentlyContinue
        if ($offload -and $offload.ReceiveSideScaling) {
            $state.RSS = [string]$offload.ReceiveSideScaling
        }
    } catch {}

    # Fallback to netsh if either AutoTuningLevel or RSS is missing/unknown
    if (-not $state.AutoTuningLevel -or $state.AutoTuningLevel -eq 'Unknown' -or -not $state.RSS -or $state.RSS -eq 'Unknown') {
        try {
            $netsh = netsh int tcp show global 2>$null | Out-String
            if ((-not $state.AutoTuningLevel -or $state.AutoTuningLevel -eq 'Unknown') -and $netsh -match 'Receive Window Auto-Tuning Level\s*:\s*(\w+)') {
                $state.AutoTuningLevel = $Matches[1]
            }
            if ((-not $state.RSS -or $state.RSS -eq 'Unknown') -and $netsh -match 'Receive-Side Scaling State\s*:\s*(\w+)') {
                $state.RSS = $Matches[1]
            }
        } catch {}
    }

    # 3. QoS
    $qosPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched'
    if (Test-Path -LiteralPath $qosPath) {
        try {
            $limit = Get-ItemPropertyValue -LiteralPath $qosPath -Name 'NonBestEffortLimit' -ErrorAction SilentlyContinue
            if ($null -ne $limit) { $state.NonBestEffortLimit = [int64]$limit -band 4294967295L }
        } catch {}
    }

    # 4. Delivery Optimization
    $doPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config'
    if (Test-Path -LiteralPath $doPath) {
        try {
            $dom = Get-ItemPropertyValue -LiteralPath $doPath -Name 'DODownloadMode' -ErrorAction SilentlyContinue
            if ($null -ne $dom) { $state.DODownloadMode = [int64]$dom -band 4294967295L }
        } catch {}
    }

    # 5. Adapter Link Speed
    try {
        $adapter = $null
        if (Get-Command Get-GameAdapter -ErrorAction SilentlyContinue) {
            $adapter = Get-GameAdapter
        } else {
            $adapter = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | Select-Object -First 1
        }
        if ($adapter -and $adapter.LinkSpeed) {
            $state.LinkSpeed = [string]$adapter.LinkSpeed
        }
    } catch {}

    return $state
}

function Get-NetworkThrottleStatus {
    param(
        [hashtable]$StateOverride = $null
    )

    $state = if ($StateOverride) { $StateOverride } else { Get-LiveNetworkThrottleState }
    $items = [Collections.Generic.List[object]]::new()

    # 1. NetworkThrottlingIndex
    $nti = $state.NetworkThrottlingIndex
    $ntiStatus = 'Optimal'
    $ntiDisplay = ''
    if ($null -eq $nti) {
        $ntiStatus = 'Throttled'
        $ntiDisplay = 'Not Set (Windows defaults to 10)'
    } elseif ($nti -eq 0xFFFFFFFF -or $nti -eq 4294967295 -or $nti -eq -1) {
        $ntiStatus = 'Optimal'
        $ntiDisplay = '0xFFFFFFFF (Disabled - No Throttling)'
    } elseif ($nti -eq 10) {
        $ntiStatus = 'Throttled'
        $ntiDisplay = '10 (Default Windows Multimedia Throttling)'
    } else {
        $ntiStatus = 'Warning'
        $ntiDisplay = "$nti (Custom)"
    }
    $items.Add([pscustomobject]@{
        Id          = 'network-throttling-index'
        CurrentVal  = $nti
        DisplayVal  = $ntiDisplay
        Status      = $ntiStatus
        OptimalVal  = '0xFFFFFFFF (Disabled)'
    })

    # 2. SystemResponsiveness
    $sr = $state.SystemResponsiveness
    $srStatus = 'Optimal'
    $srDisplay = ''
    if ($null -eq $sr) {
        $srStatus = 'Optimal'
        $srDisplay = 'Not Set (Windows default 20%)'
    } elseif ($sr -eq 10) {
        $srStatus = 'Optimal'
        $srDisplay = '10% (Minimum valid reservation for background tasks)'
    } elseif ($sr -eq 20) {
        $srStatus = 'Optimal'
        $srDisplay = '20% (Windows default)'
    } elseif ($sr -lt 10) {
        $srStatus = 'Warning'
        $srDisplay = "$sr% (Treated as 20% by Windows MMCSS)"
    } else {
        $srStatus = 'Warning'
        $srDisplay = "$sr% Reserved"
    }
    $items.Add([pscustomobject]@{
        Id          = 'system-responsiveness'
        CurrentVal  = $sr
        DisplayVal  = $srDisplay
        Status      = $srStatus
        OptimalVal  = '10% or 20%'
    })

    # 3. TCP Window Auto-Tuning
    $tune = [string]$state.AutoTuningLevel
    $tuneStatus = 'Optimal'
    if ($tune -match 'Disabled|HighlyRestricted|Restricted') {
        $tuneStatus = 'Throttled'
    } elseif ($tune -match 'Experimental') {
        $tuneStatus = 'Warning'
    } elseif ($tune -match 'Normal') {
        $tuneStatus = 'Optimal'
    } else {
        $tuneStatus = 'Warning'
    }
    $items.Add([pscustomobject]@{
        Id          = 'tcp-autotuning'
        CurrentVal  = $tune
        DisplayVal  = $tune
        Status      = $tuneStatus
        OptimalVal  = 'Normal'
    })

    # 4. RSS
    $rss = [string]$state.RSS
    $rssStatus = 'Optimal'
    if ($rss -match 'Disabled') {
        $rssStatus = 'Warning'
    } elseif ($rss -match 'Enabled') {
        $rssStatus = 'Optimal'
    } else {
        $rssStatus = 'Warning'
    }
    $items.Add([pscustomobject]@{
        Id          = 'receive-side-scaling'
        CurrentVal  = $rss
        DisplayVal  = $rss
        Status      = $rssStatus
        OptimalVal  = 'Enabled'
    })

    # 5. QoS NonBestEffortLimit
    $qos = $state.NonBestEffortLimit
    $qosStatus = 'Optimal'
    $qosDisplay = ''
    if ($null -eq $qos) {
        $qosStatus = 'Optimal'
        $qosDisplay = 'Not Configured (Standard OS Behavior)'
    } elseif ($qos -eq 0) {
        $qosStatus = 'Optimal'
        $qosDisplay = '0% (Disabled Bandwidth Reservation)'
    } elseif ($qos -ge 0 -and $qos -le 100) {
        $qosStatus = 'Optimal'
        $qosDisplay = "$qos% Reservable ceiling (not a fixed bandwidth cap)"
    } else {
        $qosStatus = 'Warning'
        $qosDisplay = "$qos% Bandwidth Reservable"
    }
    $items.Add([pscustomobject]@{
        Id          = 'qos-limit'
        CurrentVal  = $qos
        DisplayVal  = $qosDisplay
        Status      = $qosStatus
        OptimalVal  = 'Preserve existing QoS policy'
    })

    # 6. Delivery Optimization
    $dom = $state.DODownloadMode
    $domStatus = 'Optimal'
    $domDisplay = ''
    if ($null -eq $dom) {
        $domStatus = 'Optimal'
        $domDisplay = 'Not Configured (Standard Windows Peering)'
    } elseif ($dom -eq 0) {
        $domStatus = 'Optimal'
        $domDisplay = '0 (HTTP Only - No P2P Upload)'
    } elseif ($dom -eq 1) {
        $domStatus = 'Optimal'
        $domDisplay = '1 (Local Network LAN Only)'
    } elseif ($dom -eq 3) {
        $domStatus = 'Warning'
        $domDisplay = '3 (Internet P2P Peering Enabled)'
    } elseif ($dom -eq 99) {
        $domStatus = 'Optimal'
        $domDisplay = '99 (Simple Mode - No P2P)'
    } else {
        $domStatus = 'Warning'
        $domDisplay = "$dom (Custom Mode)"
    }
    $items.Add([pscustomobject]@{
        Id          = 'delivery-optimization'
        CurrentVal  = $dom
        DisplayVal  = $domDisplay
        Status      = $domStatus
        OptimalVal  = '0 (HTTP Only) or Default'
    })

    # 7. Link Speed
    $link = [string]$state.LinkSpeed
    $linkStatus = 'Optimal'
    if ($link -match '(?i)(^|\D)(10|100)\s*Mbps\b') {
        $linkStatus = 'Warning'
    }
    $items.Add([pscustomobject]@{
        Id          = 'link-speed'
        CurrentVal  = $link
        DisplayVal  = $link
        Status      = $linkStatus
        OptimalVal  = '1 Gbps+'
    })

    $warningCount = @($items | Where-Object { $_.Status -eq 'Warning' }).Count
    $throttledCount = @($items | Where-Object { $_.Status -eq 'Throttled' }).Count
    $issuesCount = $warningCount + $throttledCount

    return [pscustomobject]@{
        Items          = @($items)
        IssuesCount    = $issuesCount
        ThrottledCount = $throttledCount
        WarningCount   = $warningCount
        RawState       = $state
    }
}

function Backup-NetworkThrottleState {
    param(
        [hashtable]$State,
        [string]$Path,
        [switch]$TrackChanges
    )

    # A retry may capture newly changed settings in the active journal.
    Assert-NetworkThrottleState $State
    if (Test-Path -LiteralPath $Path) {
        $validation = Test-NetworkThrottleBackupFile -Path $Path
        if (-not $validation.Valid) {
            throw "Existing backup file at '$Path' is invalid or corrupt: $($validation.Error)"
        }
        # If the existing backup was already restored (cycle finished), allow capturing new baseline
        if (-not $validation.Restored) {
            # Active baseline exists; do not overwrite
            return
        }
    }

    $parentDir = [System.IO.Path]::GetDirectoryName($Path)
    if (-not [string]::IsNullOrEmpty($parentDir) -and -not (Test-Path -LiteralPath $parentDir)) {
        [System.IO.Directory]::CreateDirectory($parentDir) | Out-Null
    }

    $backupPayload = [pscustomobject]@{
        Timestamp = (Get-Date -Format 'o')
        Restored  = $false
        State     = $State
    }
    if ($TrackChanges) {
        $backupPayload | Add-Member -NotePropertyName ChangedSettings -NotePropertyValue @()
        $backupPayload | Add-Member -NotePropertyName PendingSetting -NotePropertyValue $null
    }

    Write-NetBoostJsonFile -Path $Path -Value $backupPayload

    # Immediately verify written file exists and can be parsed
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Failed to verify backup file creation at '$Path'."
    }
}

function Set-NetworkThrottleValue {
    param($Definition, $Value, [hashtable]$StateOverride)

    if ($null -ne $StateOverride) {
        $StateOverride[$Definition.StateKey] = $Value
        return
    }
    if ($Definition.Type -eq 'NetTcp') {
        $argument = '{0}={1}' -f $Definition.NetshOption, $Value
        $output = & netsh int tcp set global $argument 2>&1
        if ($LASTEXITCODE -ne 0) { throw "netsh $argument failed: $output" }
        return
    }
    if ($null -eq $Value) {
        $failure = Remove-RegistryPropertySafely -LiteralPath $Definition.RegPath -Name $Definition.RegName
        if ($failure) { throw $failure }
        return
    }
    if (-not (Test-Path -LiteralPath $Definition.RegPath)) {
        New-Item -Path $Definition.RegPath -Force -ErrorAction Stop | Out-Null
    }
    # Windows PowerShell's Registry provider expects a signed Int32 for a DWORD.
    $dword = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$Value), 0)
    Set-ItemProperty -LiteralPath $Definition.RegPath -Name $Definition.RegName -Value $dword -Type DWord -Force -ErrorAction Stop
}

function Invoke-NetworkThrottleChange {
    param([hashtable]$StateOverride, [string]$BackupFilePath, [bool]$ApplyChanges = $true, [switch]$Restore)

    $target = if ($BackupFilePath) { [IO.Path]::GetFullPath($BackupFilePath) } else { Get-NetworkThrottleDefaultBackupPath }
    $result = [pscustomobject]@{
        Success = $false
        Errors = @()
        BackupPath = $target
        RestoredFromBackup = $false
        AlreadyRestored = $false
        State = $StateOverride
    }
    $lock = $null
    try {
        if (-not $ApplyChanges) {
            if ($null -eq $StateOverride) { $result.State = Get-LiveNetworkThrottleState }
            $result | Add-Member -NotePropertyName DryRun -NotePropertyValue $true
            $result.Success = $true
            return $result
        }
        if ($Restore -and -not [IO.File]::Exists($target)) { throw 'No network backup found.' }
        if ($null -eq $StateOverride -and (Get-Command Ensure-Admin -ErrorAction SilentlyContinue)) { Ensure-Admin }
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        $lock = [IO.File]::Open("$target.lock", 'OpenOrCreate', 'ReadWrite', 'None')

        if ($Restore) {
            $backup = Test-NetworkThrottleBackupFile -Path $target
            if (-not $backup.Valid) { throw "Invalid network backup: $($backup.Error)" }
            if ($backup.Restored) {
                $result.AlreadyRestored = $true
                $result.Success = $true
                return $result
            }
        }
        if ($null -eq $StateOverride) { $result.State = Get-LiveNetworkThrottleState }
        if (-not $Restore) {
            Backup-NetworkThrottleState -State $result.State -Path $target -TrackChanges
            $backup = Test-NetworkThrottleBackupFile -Path $target
            if (-not $backup.Valid) { throw $backup.Error }
        }

        $journal = $backup.Parsed
        $tracksChanges = $null -ne $journal.PSObject.Properties['ChangedSettings']
        $settings = @(Get-NetworkThrottleDefinitions | Where-Object StateKey)
        # Reconcile an interrupted write before another setting can claim the pending slot.
        if ($journal.PendingSetting) {
            $key = $journal.PendingSetting
            $setting = $settings | Where-Object StateKey -eq $key
            if ($result.State[$key] -eq $setting.OptimalVal) { $journal.ChangedSettings = @($journal.ChangedSettings) + $key }
            elseif ($result.State[$key] -ne $journal.State.$key) { throw "Interrupted change to $key conflicts with its current value." }
            $journal.PendingSetting = $null
            Write-NetBoostJsonFile -Path $target -Value $journal
        }
        $expected = @{}
        foreach ($setting in $settings) {
            $key = $setting.StateKey
            $current = $result.State[$key]
            $value = $setting.OptimalVal
            if ($Restore) {
                if ($tracksChanges -and $key -notin $journal.ChangedSettings) { continue }
                $value = $journal.State.$key
                # Older backups only recorded a baseline. Restrict them to plausible NetBoost changes.
                if (-not $tracksChanges -and $value -eq $setting.OptimalVal) { continue }
                if ($current -eq $value) { continue }
                if ($current -ne $setting.OptimalVal) {
                    $result.Errors += "Restore skipped $key because its value differs from both the backup and the NetBoost setting."
                    continue
                }
            }
            if ($current -eq $value) { continue }
            $recordChange = -not $Restore -and $tracksChanges -and $key -notin $journal.ChangedSettings
            if ($recordChange) {
                $journal.State | Add-Member -NotePropertyName $key -NotePropertyValue $current -Force
                $journal.PendingSetting = $key
                Write-NetBoostJsonFile -Path $target -Value $journal
            }
            try {
                Set-NetworkThrottleValue -Definition $setting -Value $value -StateOverride $StateOverride
                $expected[$key] = $value
            } catch {
                $result.Errors += ('{0}: {1}' -f $key, $_.Exception.Message)
                if ($recordChange) { break }
                continue
            }
            if ($recordChange) {
                $journal.ChangedSettings = @($journal.ChangedSettings) + $key
                $journal.PendingSetting = $null
                Write-NetBoostJsonFile -Path $target -Value $journal
            }
        }
        if ($null -eq $StateOverride) { $result.State = Get-LiveNetworkThrottleState }
        foreach ($key in $expected.Keys) {
            if ($result.State[$key] -ne $expected[$key]) { $result.Errors += "Verification failed for $key." }
        }
        if ($Restore -and $result.Errors.Count -eq 0) {
            $result.RestoredFromBackup = $true
            $journal | Add-Member -NotePropertyName Restored -NotePropertyValue $true -Force
            Write-NetBoostJsonFile -Path $target -Value $journal
        }
        $result.Success = $result.Errors.Count -eq 0
    } catch {
        $result.Errors += $_.Exception.Message
    } finally {
        if ($lock) { $lock.Dispose() }
    }
    return $result
}

function Optimize-NetworkThrottle {
    param([hashtable]$StateOverride = $null, [string]$BackupFilePath = $null, [bool]$ApplyChanges = $true)
    Invoke-NetworkThrottleChange @PSBoundParameters
}

function Restore-NetworkThrottle {
    param([hashtable]$StateOverride = $null, [string]$BackupFilePath = $null, [bool]$ApplyChanges = $true)
    Invoke-NetworkThrottleChange @PSBoundParameters -Restore
}

function Show-NetworkThrottleCenter {
    param(
        [scriptblock]$InputReader = $null
    )

    $ui = Get-NetBoostNetworkThrottleText
    $hasUi = [bool](Get-Command Start-UiActivity -ErrorAction SilentlyContinue)

    while ($true) {
        if (Get-Command Test-NetBoostInteractiveConsole -ErrorAction SilentlyContinue) {
            if (Test-NetBoostInteractiveConsole) { try { Clear-Host } catch {} }
        }
        $scanAct = if ($hasUi) { Start-UiActivity -Label $ui.ScanningStatus -QuietWhenRedirected } else { $null }
        try {
            $status = Get-NetworkThrottleStatus
        } finally {
            if ($scanAct) { Complete-UiActivity -Handle $scanAct -Status Clear }
        }

        if (Get-Command Write-UiHeader -ErrorAction SilentlyContinue) {
            Write-UiHeader $ui.Header 'Tools'
        } else {
            Write-Host "=== $($ui.Header) ===" -ForegroundColor Cyan
        }

        if (Get-Command Write-Line -ErrorAction SilentlyContinue) {
            Write-Line "  $($ui.SubHeader)" Gray
            Write-Line ''
        } else {
            Write-Host "  $($ui.SubHeader)`n" -ForegroundColor Gray
        }

        # Print Items Table
        foreach ($item in $status.Items) {
            $badgeColor = [ConsoleColor]::Green
            $badgeText = $ui.OptimalBadge
            if ($item.Status -eq 'Throttled') {
                $badgeColor = [ConsoleColor]::Red
                $badgeText = $ui.ThrottledBadge
            } elseif ($item.Status -eq 'Warning') {
                $badgeColor = [ConsoleColor]::Yellow
                $badgeText = $ui.WarningBadge
            }

            $title = switch ($item.Id) {
                'network-throttling-index' { $ui.ItemNti }
                'system-responsiveness'   { $ui.ItemResp }
                'tcp-autotuning'          { $ui.ItemTcpTune }
                'receive-side-scaling'    { $ui.ItemRss }
                'qos-limit'               { $ui.ItemQos }
                'delivery-optimization'   { $ui.ItemDo }
                'link-speed'              { $ui.ItemLinkSpeed }
                default                   { $item.Id }
            }

            Write-Host ("  {0,-14} " -f $badgeText) -NoNewline -ForegroundColor $badgeColor
            Write-Host ("{0}" -f $title) -ForegroundColor White
            Write-Host ("                 -> $($item.DisplayVal)") -ForegroundColor Gray
        }

        Write-Host ''
        $totalItems = @($status.Items).Count
        $healthyCount = [Math]::Max(0, $totalItems - $status.IssuesCount)
        if ($totalItems -gt 0 -and (Get-Command Format-UiProgressBar -ErrorAction SilentlyContinue)) {
            $healthBar = Format-UiProgressBar -Current $healthyCount -Total $totalItems -Width 16
            $healthColor = if ($status.IssuesCount -eq 0) { [ConsoleColor]::Green } else { [ConsoleColor]::Yellow }
            if (Get-Command Write-Line -ErrorAction SilentlyContinue) {
                Write-Line ("  {0,-18}: {1} ({2}/{3})" -f $ui.HealthLabel, $healthBar, $healthyCount, $totalItems) $healthColor
            } else {
                Write-Host ("  {0,-18}: {1} ({2}/{3})" -f $ui.HealthLabel, $healthBar, $healthyCount, $totalItems) -ForegroundColor $healthColor
            }
        }
        if ($status.IssuesCount -eq 0) {
            if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                Write-Status Ok $ui.SummaryHealthy
            } else {
                Write-Host "  [OK] $($ui.SummaryHealthy)" -ForegroundColor Green
            }
        } else {
            if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                Write-Status Warning ($ui.SummaryIssues -f $status.IssuesCount)
            } else {
                Write-Host ("  [!] " + ($ui.SummaryIssues -f $status.IssuesCount)) -ForegroundColor Yellow
            }
        }

        Write-Host ''
        if (Get-Command Write-MenuItem -ErrorAction SilentlyContinue) {
            Write-MenuItem '1' $ui.MenuOptimize Green 'Ok'
            Write-MenuItem '2' $ui.MenuRestore Yellow 'Reset'
            Write-MenuItem '3' $ui.MenuRefresh Cyan 'Test'
            Write-MenuItem '0' $ui.MenuBack Red 'Back'
        } else {
            Write-Host "  [1] $($ui.MenuOptimize)" -ForegroundColor Green
            Write-Host "  [2] $($ui.MenuRestore)" -ForegroundColor Yellow
            Write-Host "  [3] $($ui.MenuRefresh)" -ForegroundColor Cyan
            Write-Host "  [0] $($ui.MenuBack)" -ForegroundColor Red
        }

        Write-Host ''
        $reader = if ($InputReader) { $InputReader } else {
            if (Get-Command Read-UiInput -ErrorAction SilentlyContinue) { { Read-UiInput $ui.PromptChoice } } else { { Read-Host $ui.PromptChoice } }
        }
        $choice = [string](& $reader)

        switch ($choice) {
            '1' {
                try {
                    $optAct = if ($hasUi) { Start-UiActivity -Label $ui.OptimizingStatus -QuietWhenRedirected } else { $null }
                    try {
                        $res = Optimize-NetworkThrottle
                    } finally {
                        if ($optAct) { Complete-UiActivity -Handle $optAct -Status Clear }
                    }
                    if ($res.Success) {
                        $elapsedSuffix = if ($optAct -and (Get-Command Format-UiElapsed -ErrorAction SilentlyContinue)) { " ($(Format-UiElapsed $optAct.Stopwatch.Elapsed.TotalSeconds))" } else { '' }
                        if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                            Write-Status Ok (($ui.OptSuccess -f $res.BackupPath) + $elapsedSuffix)
                        } else {
                            Write-Host (($ui.OptSuccess -f $res.BackupPath) + $elapsedSuffix) -ForegroundColor Green
                        }
                    } else {
                        $errSummary = $res.Errors -join '; '
                        if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                            Write-Status Error ($ui.OptFailed -f $errSummary)
                        } else {
                            Write-Host ($ui.OptFailed -f $errSummary) -ForegroundColor Red
                        }
                    }
                } catch {
                    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
                }
                if (Get-Command Pause-Back -ErrorAction SilentlyContinue) { Pause-Back } else { Read-Host 'Press Enter to continue...' }
            }
            '2' {
                try {
                    $resAct = if ($hasUi) { Start-UiActivity -Label $ui.RestoringStatus -QuietWhenRedirected } else { $null }
                    try {
                        $res = Restore-NetworkThrottle
                    } finally {
                        if ($resAct) { Complete-UiActivity -Handle $resAct -Status Clear }
                    }
                    if ($res.Success) {
                        $message = if ($res.AlreadyRestored) { $ui.AlreadyRestored } else { $ui.RestoreSuccess -f $res.BackupPath }
                        $elapsedSuffix = if ($resAct -and -not $res.AlreadyRestored -and (Get-Command Format-UiElapsed -ErrorAction SilentlyContinue)) { " ($(Format-UiElapsed $resAct.Stopwatch.Elapsed.TotalSeconds))" } else { '' }
                        if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                            Write-Status Ok ($message + $elapsedSuffix)
                        } else {
                            Write-Host ($message + $elapsedSuffix) -ForegroundColor Green
                        }
                    } else {
                        $errSummary = $res.Errors -join '; '
                        if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
                            Write-Status Error ($ui.RestoreFailed -f $errSummary)
                        } else {
                            Write-Host ($ui.RestoreFailed -f $errSummary) -ForegroundColor Red
                        }
                    }
                } catch {
                    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
                }
                if (Get-Command Pause-Back -ErrorAction SilentlyContinue) { Pause-Back } else { Read-Host 'Press Enter to continue...' }
            }
            '3' {
                # Rescan loop
                continue
            }
            '0' {
                return
            }
            default {
                Write-Host 'Invalid choice.' -ForegroundColor Red
                Start-Sleep -Milliseconds 600
            }
        }
    }
}
