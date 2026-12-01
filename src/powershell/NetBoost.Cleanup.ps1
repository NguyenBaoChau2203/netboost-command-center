#Requires -Version 5.1
# Terminal cleanup policies, validation, dispatch and local console logging.
$script:DetailedCleanupLogs = $false
$script:CleanupDisplayState = $null

function New-CleanupDisplayState {
    param([scriptblock]$KeyReader = $null)

    $canReadKeys = $null -ne $KeyReader
    if (-not $canReadKeys) {
        try {
            if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) {
                $null = [Console]::KeyAvailable
                $canReadKeys = $true
            }
        } catch { $canReadKeys = $false }
    }
    if ($null -eq $KeyReader) {
        $KeyReader = {
            # Check without waiting; cap work if many keys were queued.
            for ($index = 0; $index -lt 32 -and [Console]::KeyAvailable; $index++) {
                $key = [Console]::ReadKey($true)
                if ($key.Key -eq [ConsoleKey]::Spacebar) { return [ConsoleKey]::Spacebar }
            }
            return $null
        }
    }
    return [pscustomobject]@{ Muted = $false; HintShown = $false; CanReadKeys = $canReadKeys; KeyReader = $KeyReader }
}

function Test-CleanupItemDisplaySkipped {
    $state = $script:CleanupDisplayState
    if ($null -eq $state) { return $false }
    if ($state.Muted) { return $true }
    if (-not $state.CanReadKeys) { return $false }

    if (-not $state.HintShown) {
        $hint = if ($Language -eq 'EN') { 'Press Space to hide file details and wait for the cleanup results.' } else { 'Nhan Space de an danh sach tep va cho ket qua don dep.' }
        Write-Line $hint DarkGray
        $state.HintShown = $true
    }
    try { $key = & $state.KeyReader }
    catch { $state.CanReadKeys = $false; return $false }
    if ($key -eq [ConsoleKey]::Spacebar) {
        $state.Muted = $true
        $message = if ($Language -eq 'EN') { 'File details hidden. Cleanup continues; results will appear when complete.' } else { 'Da an danh sach tep. Don dep van tiep tuc; ket qua se hien khi hoan tat.' }
        Write-Line $message Cyan
        return $true
    }
    return $false
}

function Test-CleanupLockedError {
    param([System.Management.Automation.ErrorRecord]$ErrorRecord)

    if ($null -eq $ErrorRecord -or $null -eq $ErrorRecord.Exception) {
        return $false
    }

    $exception = $ErrorRecord.Exception.GetBaseException()
    if (($exception.HResult -band 0xffff) -in @(5, 32, 33)) { return $true }
    if ($exception -is [System.UnauthorizedAccessException]) {
        return $true
    }

    $message = $exception.Message
    return ($message -match 'being used by another process|process cannot access|access.*denied|used by|in use|locked')
}

function Format-CleanupLogPath {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return ''
    }

    if ($script:DetailedCleanupLogs) {
        return $Path
    }

    if ($Path -eq 'Recycle Bin') {
        return $Path
    }

    try {
        $trimmed = $Path.TrimEnd('\', '/')
        $leaf = [IO.Path]::GetFileName($trimmed)
        if ([string]::IsNullOrWhiteSpace($leaf)) {
            return '[path hidden]'
        }
        return ('...\{0}' -f $leaf)
    } catch {
        return '[path hidden]'
    }
}

function Format-CleanupErrorMessage {
    param(
        [string]$Message,
        [string]$Path = ''
    )

    if ([string]::IsNullOrWhiteSpace($Message) -or $script:DetailedCleanupLogs -or [string]::IsNullOrWhiteSpace($Path)) {
        return $Message
    }

    $sanitized = $Message
    try {
        $maskedPath = Format-CleanupLogPath -Path $Path
        $normalized = $Path.TrimEnd('\', '/')
        if ($normalized) {
            $sanitized = [regex]::Replace($sanitized, [regex]::Escape($normalized), $maskedPath, [Text.RegularExpressions.RegexOptions]::IgnoreCase)
            $parent = [IO.Path]::GetDirectoryName($normalized)
            if ($parent) {
                $sanitized = [regex]::Replace($sanitized, [regex]::Escape($parent), '...', [Text.RegularExpressions.RegexOptions]::IgnoreCase)
            }
        }
    } catch {}
    return $sanitized
}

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

    if ($script:UiInteractiveLineActive) { Clear-UiInteractiveLine }
    if ($null -ne $script:CleanupRunStats -and $TargetId -and ($Level -eq 'WARN' -or $Level -eq 'ERROR' -or $Level -eq 'SKIP_LOCKED')) {
        [void]$script:CleanupRunStats.WarnedTargets.Add($TargetId)
    }
    $isItem = $ItemEvent.IsPresent -or $Level -eq 'DELETE_OK' -or $Level -eq 'DELETE_DIR' -or $Level -eq 'SKIP_LOCKED'
    if ($isItem -and $null -ne $script:CleanupDisplayState) {
        if ($script:CleanupDisplayState.Muted) { return }
        if (Test-CleanupItemDisplaySkipped) { return }
    }

    $timestamp = [datetime]::Now.ToString('o')
    $displayPath = ''
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        if ($script:DetailedCleanupLogs -or $Path -eq 'Recycle Bin') {
            $displayPath = $Path
        } else {
            try {
                $leaf = [IO.Path]::GetFileName($Path.TrimEnd('\', '/'))
                $displayPath = if ([string]::IsNullOrWhiteSpace($leaf)) { '[path hidden]' } else { ('...\{0}' -f $leaf) }
            } catch {
                $displayPath = '[path hidden]'
            }
        }
    }

    $pathText = if (-not [string]::IsNullOrWhiteSpace($displayPath)) { (' path="{0}"' -f $displayPath) } else { '' }
    $sizeText = if ($null -ne $Bytes) { (' bytes={0}' -f $Bytes) } else { '' }
    $targetText = if (-not [string]::IsNullOrWhiteSpace($TargetId)) { (' target={0}' -f $TargetId) } else { '' }

    Write-Line ("[{0}] {1}{2}{3}{4} {5}" -f $timestamp, $Level, $targetText, $pathText, $sizeText, $Message) Gray
}

function New-CleanupTargetDefinition {
    param(
        [string]$Id,
        [string]$Label,
        [string]$DisplayPath,
        [string[]]$Paths,
        [ValidateSet('low', 'medium', 'high')]
        [string]$Risk,
        [bool]$RequiresConfirmation,
        [ValidateSet('filesystem', 'recycle-bin', 'delivery-optimization', 'component-store', 'windows-update-downloads')]
        [string]$Action = 'filesystem',
        [bool]$DeepOnly = $false,
        [int]$SafeMinAgeMinutes = 0,
        [int]$DeepMinAgeMinutes = 0,
        [string[]]$IncludePatterns = @('*'),
        [string[]]$ExcludePathSegments = @(),
        [string]$Description = ''
    )

    return [pscustomobject]@{
        id = $Id
        label = $Label
        path = $DisplayPath
        paths = @($Paths)
        risk = $Risk
        requiresConfirmation = $RequiresConfirmation
        action = $Action
        deepOnly = $DeepOnly
        safeMinAgeMinutes = $SafeMinAgeMinutes
        deepMinAgeMinutes = $DeepMinAgeMinutes
        includePatterns = @($IncludePatterns)
        excludePathSegments = @($ExcludePathSegments)
        description = $Description
    }
}

function Get-CleanupSteamShaderCachePaths {
    $paths = New-Object 'System.Collections.Generic.List[string]'
    $localSteamCache = Join-Path $env:LOCALAPPDATA 'Steam\shadercache\730'
    if (Test-Path -LiteralPath $localSteamCache) {
        [void]$paths.Add((Resolve-Path -LiteralPath $localSteamCache).Path)
    }

    foreach ($libraryPath in @(Get-SteamLibraryPaths)) {
        $shaderPath = Join-Path $libraryPath 'steamapps\shadercache\730'
        if (Test-Path -LiteralPath $shaderPath) {
            [void]$paths.Add((Resolve-Path -LiteralPath $shaderPath).Path)
        }
    }

    return @($paths.ToArray() | Sort-Object -Unique)
}

function Get-CleanupTargetDefinitions {
    $local = $env:LOCALAPPDATA
    $windowsTemp = Join-Path $env:SystemRoot 'Temp'
    $fontCache = Join-Path $env:SystemRoot 'ServiceProfiles\LocalService\AppData\Local\FontCache'
    $prefetch = Join-Path $env:SystemRoot 'Prefetch'
    $errorReports = Join-Path $env:ProgramData 'Microsoft\Windows\WER'
    $tempLabel = if ($Language -eq 'EN') { 'User Temp' } else { 'Temp nguoi dung' }
    return @(
        New-CleanupTargetDefinition -Id 'user-temp' -Label $tempLabel -DisplayPath '%TEMP%' -Paths @($env:TEMP) -Risk 'low' -RequiresConfirmation $false -SafeMinAgeMinutes 1440 -DeepMinAgeMinutes 60 -Description 'User temporary files; safe mode preserves the newest 24 hours'
        New-CleanupTargetDefinition -Id 'windows-temp' -Label 'Windows Temp' -DisplayPath $windowsTemp -Paths @($windowsTemp) -Risk 'low' -RequiresConfirmation $false -SafeMinAgeMinutes 1440 -DeepMinAgeMinutes 60 -Description 'Windows temporary files; safe mode preserves the newest 24 hours'
        New-CleanupTargetDefinition -Id 'directx-cache' -Label 'DirectX Shader Cache' -DisplayPath (Join-Path $local 'D3DSCache') -Paths @((Join-Path $local 'D3DSCache')) -Risk 'medium' -RequiresConfirmation $false -Description 'DirectX shader cache'
        New-CleanupTargetDefinition -Id 'nvidia-cache' -Label 'NVIDIA DXCache / GLCache / NV_Cache' -DisplayPath (Join-Path $local 'NVIDIA') -Paths @((Join-Path $local 'NVIDIA\DXCache'), (Join-Path $local 'NVIDIA\GLCache'), (Join-Path $local 'NVIDIA\NV_Cache')) -Risk 'medium' -RequiresConfirmation $false -Description 'NVIDIA shader caches'
        New-CleanupTargetDefinition -Id 'steam-cache' -Label 'Steam shader cache' -DisplayPath 'Steam shader cache' -Paths @(Get-CleanupSteamShaderCachePaths) -Risk 'medium' -RequiresConfirmation $false -Description 'Steam shader cache'
        New-CleanupTargetDefinition -Id 'crash-dumps' -Label 'Crash dumps' -DisplayPath (Join-Path $local 'CrashDumps') -Paths @((Join-Path $local 'CrashDumps')) -Risk 'high' -RequiresConfirmation $true -Description 'Application crash dump files'
        New-CleanupTargetDefinition -Id 'thumbnails' -Label 'Thumbnail cache' -DisplayPath (Join-Path $local 'Microsoft\Windows\Explorer') -Paths @((Join-Path $local 'Microsoft\Windows\Explorer')) -Risk 'low' -RequiresConfirmation $false -IncludePatterns @('thumbcache_*.db') -Description 'Windows thumbnail cache databases'
        New-CleanupTargetDefinition -Id 'inet-cache' -Label 'INetCache' -DisplayPath (Join-Path $local 'Microsoft\Windows\INetCache') -Paths @((Join-Path $local 'Microsoft\Windows\INetCache')) -Risk 'low' -RequiresConfirmation $false -Description 'Windows INetCache'
        New-CleanupTargetDefinition -Id 'recycle-bin' -Label 'Recycle Bin' -DisplayPath 'Recycle Bin' -Paths @() -Risk 'high' -RequiresConfirmation $true -Action 'recycle-bin' -Description 'Windows Recycle Bin'
        New-CleanupTargetDefinition -Id 'component-store' -Label 'Windows Component Store' -DisplayPath 'DISM /StartComponentCleanup' -Paths @() -Risk 'medium' -RequiresConfirmation $true -Action 'component-store' -DeepOnly $true -Description 'Supported Windows component cleanup via DISM; ResetBase is never used'
        New-CleanupTargetDefinition -Id 'delivery-optimization' -Label 'Delivery Optimization cache' -DisplayPath 'Windows Delivery Optimization cache' -Paths @() -Risk 'low' -RequiresConfirmation $false -Action 'delivery-optimization' -Description 'Supported Delivery Optimization cache cleanup; pinned files are preserved'
        New-CleanupTargetDefinition -Id 'windows-update-downloads' -Label 'Windows Update downloads' -DisplayPath '%SystemRoot%\SoftwareDistribution\Download' -Paths @() -Risk 'high' -RequiresConfirmation $true -Action 'windows-update-downloads' -DeepOnly $true -Description 'Downloaded Windows Update packages; estimate unavailable; running wuauserv and BITS services are restored to their original states'
        New-CleanupTargetDefinition -Id 'windows-font-cache' -Label 'Windows Font Cache' -DisplayPath $fontCache -Paths @($fontCache) -Risk 'low' -RequiresConfirmation $false -Description 'Windows local font cache files'
        New-CleanupTargetDefinition -Id 'windows-prefetch' -Label 'Windows Prefetch (old .pf only)' -DisplayPath (Join-Path $prefetch '*.pf') -Paths @($prefetch) -Risk 'medium' -RequiresConfirmation $true -DeepOnly $true -SafeMinAgeMinutes 43200 -DeepMinAgeMinutes 43200 -IncludePatterns @('*.pf') -ExcludePathSegments @('ReadyBoot') -Description 'Optional deep cleanup of .pf files older than 30 days; ReadyBoot and Layout.ini are preserved'
        New-CleanupTargetDefinition -Id 'windows-error-reports' -Label 'Windows Error Reports' -DisplayPath $errorReports -Paths @($errorReports) -Risk 'low' -RequiresConfirmation $false -SafeMinAgeMinutes 1440 -DeepMinAgeMinutes 60 -Description 'Windows error report files'
    )
}

function Resolve-CleanupTargetSelection {
    param(
        [string[]]$TargetIds,
        [bool]$Deep,
        [bool]$Confirmed
    )

    $definitions = @(Get-CleanupTargetDefinitions)
    $requestedIds = @($TargetIds | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Sort-Object -Unique)
    $selected = @($definitions | Where-Object { $requestedIds -contains $_.id })
    if ($selected.Count -eq 0) {
        throw 'No supported cleanup targets selected.'
    }
    if ($selected.Count -ne $requestedIds.Count) {
        throw 'One or more cleanup targets are unsupported.'
    }

    $deepOnlySelected = @($selected | Where-Object { $_.deepOnly })
    if (-not $Deep -and $deepOnlySelected.Count -gt 0) {
        throw ('Deep mode is required for: {0}' -f (($deepOnlySelected | ForEach-Object { $_.id }) -join ', '))
    }

    $requiresConfirm = $Deep -or @($selected | Where-Object { $_.requiresConfirmation }).Count -gt 0
    if ($requiresConfirm -and -not $Confirmed) {
        throw 'Confirmation is required for selected cleanup targets.'
    }

    return $selected
}

function Invoke-CleanupTargetSet {
    param(
        [string[]]$TargetIds,
        [bool]$Deep,
        [bool]$Confirmed,
        [scriptblock]$OnTargetStart = $null,
        [scriptblock]$DisplayKeyReader = $null
    )

    $selected = @(Resolve-CleanupTargetSelection -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed)
    $previousDisplayState = $script:CleanupDisplayState
    $previousRunStats = $script:CleanupRunStats
    $script:CleanupDisplayState = New-CleanupDisplayState -KeyReader $DisplayKeyReader
    $script:CleanupRunStats = @{
        Targets = $selected.Count
        FilesChecked = 0
        DirsChecked = 0
        FilesDeleted = 0
        DirsDeleted = 0
        FilesPreserved = 0
        FilesFailed = 0
        DirsFailed = 0
        WarnedTargets = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    }
    try {
        $index = 0
        $isInteractive = [bool]((Get-Command Test-NetBoostInteractiveConsole -ErrorAction SilentlyContinue) -and (Test-NetBoostInteractiveConsole))
        $hasUiAct = [bool](Get-Command Start-UiActivity -ErrorAction SilentlyContinue)
        foreach ($target in $selected) {
            $index++
            Write-Line ($T.CleanTarget -f $index, $selected.Count, $target.label) Cyan
            if ($isInteractive -and $selected.Count -gt 1) {
                $barText = Format-UiProgressBar -Current $index -Total $selected.Count -Width 18
                Write-Line ("  {0} ({1}/{2})" -f $barText, $index, $selected.Count) DarkCyan
            }
            if ($null -ne $OnTargetStart) {
                & $OnTargetStart $target $index $selected.Count
            }

            switch ($target.action) {
                'recycle-bin' {
                    Write-CleanupEvent -Level INFO -TargetId $target.id -TargetLabel $target.label -Path 'Recycle Bin' -Message 'Clearing Recycle Bin'
                    $binAct = if ($hasUiAct) { Start-UiActivity -Label $T.UiEmptyingBin -QuietWhenRedirected } else { $null }
                    try {
                        Clear-RecycleBin -Force -ErrorAction Stop
                        if ($binAct) { Complete-UiActivity -Handle $binAct -Status Clear }
                        Write-CleanupEvent -Level SUMMARY -TargetId $target.id -TargetLabel $target.label -Path 'Recycle Bin' -Message 'Recycle Bin cleanup completed'
                    } catch {
                        if ($binAct) { Complete-UiActivity -Handle $binAct -Status Clear }
                        Write-CleanupEvent -Level WARN -TargetId $target.id -TargetLabel $target.label -Path 'Recycle Bin' -Message $_.Exception.Message
                    }
                }
                'delivery-optimization' {
                    Invoke-DeliveryOptimizationCleanup -TargetId $target.id -TargetLabel $target.label
                }
                'component-store' {
                    Invoke-ComponentStoreCleanup -TargetId $target.id -TargetLabel $target.label
                }
                'windows-update-downloads' {
                    Invoke-WindowsUpdateDownloadCleanup -TargetId $target.id -TargetLabel $target.label
                }
                default {
                    $minAgeMinutes = if ($Deep) { $target.deepMinAgeMinutes } else { $target.safeMinAgeMinutes }
                    if ($target.paths.Count -eq 0) {
                        Write-CleanupEvent -Level INFO -TargetId $target.id -Message $T.CleanNoPaths
                    }
                    foreach ($path in @($target.paths)) {
                        Remove-FolderContents -Path $path -Label $target.label -MinAgeMinutes $minAgeMinutes -IncludePatterns $target.includePatterns -ExcludePathSegments $target.excludePathSegments -TargetId $target.id
                    }
                }
            }
        }
        if ($selected.Count -gt 1) {
            $s = $script:CleanupRunStats
            Write-Line ($T.CleanGroupSummary -f $s.FilesChecked, $s.DirsChecked, $s.FilesDeleted, $s.DirsDeleted, $s.FilesPreserved, $s.FilesFailed, $s.DirsFailed, $s.WarnedTargets.Count) Magenta
        }
        Write-Line ($T.CleanRunEnd -f $selected.Count) Cyan
    } finally {
        $script:CleanupDisplayState = $previousDisplayState
        $script:CleanupRunStats = $previousRunStats
    }
}
