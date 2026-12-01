#Requires -Version 5.1

$script:UiForceNonInteractive = $false
$script:UiInteractiveLineActive = $false
$script:UiInteractiveLastLength = 0

function Test-NetBoostInteractiveConsole {
    if ($script:UiForceNonInteractive) { return $false }
    try {
        if ([Console]::IsOutputRedirected) { return $false }
        return ([Console]::WindowWidth -gt 0)
    } catch {
        return $false
    }
}

function Test-NetBoostUnicodeConsole {
    if (-not (Test-NetBoostInteractiveConsole)) { return $false }
    if (-not [string]::IsNullOrEmpty($env:WT_SESSION)) { return $true }
    if (-not [string]::IsNullOrEmpty($env:TERM_PROGRAM)) { return $true }
    if ($env:ConEmuANSI -eq 'ON') { return $true }
    return $false
}

function ConvertTo-UiSafeString {
    param([AllowNull()][string]$Text)

    if ([string]::IsNullOrEmpty($Text)) { return '' }
    if (Get-Command Convert-UiText -ErrorAction SilentlyContinue) {
        return (Convert-UiText $Text)
    }
    return $Text
}

function Set-NetBoostWindowTitle {
    param([string]$Subtitle = '')

    if (-not (Test-NetBoostInteractiveConsole)) { return }
    $baseTitle = if (-not [string]::IsNullOrWhiteSpace($script:AppName)) { $script:AppName } else { 'NetBoost Command Center' }
    $fullTitle = if ([string]::IsNullOrWhiteSpace($Subtitle)) {
        $baseTitle
    } else {
        '{0} - {1}' -f $baseTitle, (ConvertTo-UiSafeString $Subtitle)
    }
    if ($fullTitle.Length -gt 120) {
        $fullTitle = $fullTitle.Substring(0, 117) + '...'
    }
    try { [Console]::Title = $fullTitle } catch {}
}

function Format-UiProgressBar {
    param(
        [int]$Current,
        [int]$Total,
        [int]$Width = 16,
        [switch]$Unicode
    )

    $barWidth = [Math]::Max(4, $Width)
    $useUnicode = if ($PSBoundParameters.ContainsKey('Unicode')) { [bool]$Unicode } else { Test-NetBoostUnicodeConsole }
    $safeTotal = [Math]::Max(1, $Total)
    $clamped = [Math]::Min($safeTotal, [Math]::Max(0, $Current))
    $ratio = $clamped / [double]$safeTotal
    $filled = [int][Math]::Round($ratio * $barWidth)
    $filled = [Math]::Min($barWidth, [Math]::Max(0, $filled))
    $percent = [int][Math]::Round($ratio * 100)
    $percent = [Math]::Min(100, [Math]::Max(0, $percent))

    $fillChar = if ($useUnicode) { [char]0x2588 } else { '#' }
    $emptyChar = if ($useUnicode) { [char]0x2591 } else { '-' }
    $bar = ('{0}{1}' -f ([string]::new($fillChar, $filled)), ([string]::new($emptyChar, $barWidth - $filled)))
    return ('[{0}] {1,3}%' -f $bar, $percent)
}

function Format-UiElapsed {
    param([double]$Seconds)

    $safe = if ($Seconds -lt 0.0) { 0.0 } else { $Seconds }
    if ($safe -lt 10.0) {
        return ('{0}s' -f $safe.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture))
    }
    if ($safe -lt 60.0) {
        return ('{0}s' -f $safe.ToString('0.0', [Globalization.CultureInfo]::InvariantCulture))
    }
    $mins = [int][Math]::Floor($safe / 60.0)
    $rem = [int][Math]::Floor($safe % 60.0)
    return ('{0}m {1:00}s' -f $mins, $rem)
}

function Write-UiDivider {
    param(
        [int]$Width = 68,
        [ConsoleColor]$Color = [ConsoleColor]::DarkCyan
    )

    $lineWidth = [Math]::Max(20, $Width)
    $char = if (Test-NetBoostUnicodeConsole) { [char]0x2500 } else { '-' }
    $text = [string]::new($char, $lineWidth)
    if (Get-Command Write-Line -ErrorAction SilentlyContinue) {
        Write-Line $text $Color
    } else {
        Write-Host $text -ForegroundColor $Color
    }
}

function Write-UiBannerHint {
    param(
        [string]$Text,
        [ConsoleColor]$Color = [ConsoleColor]::DarkGray
    )

    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $safe = ConvertTo-UiSafeString $Text
    if (Get-Command Write-Line -ErrorAction SilentlyContinue) {
        Write-Line "  $safe" $Color
    } else {
        Write-Host "  $safe" -ForegroundColor $Color
    }
}

function Write-UiComparisonBar {
    param(
        [string]$Label,
        [double]$ValueMs,
        [double]$MaxMs,
        [bool]$Highlight = $false
    )

    $useUnicode = Test-NetBoostUnicodeConsole
    $barWidth = 18
    $fillChar = if ($useUnicode) { [char]0x2588 } else { '#' }
    $emptyChar = if ($useUnicode) { [char]0x2591 } else { '-' }

    if ([double]::IsInfinity($ValueMs) -or [double]::IsNaN($ValueMs) -or $ValueMs -lt 0) {
        $bar = [string]::new($emptyChar, $barWidth)
        $color = [ConsoleColor]::DarkRed
        $line = ('  {0,-11} [{1}] timeout' -f $Label, $bar)
    } else {
        $safeMax = if ([double]::IsInfinity($MaxMs) -or $MaxMs -le 0) { [Math]::Max(1.0, $ValueMs) } else { $MaxMs }
        $filled = [int][Math]::Round(($ValueMs / $safeMax) * $barWidth)
        if ($ValueMs -gt 0 -and $filled -lt 1) { $filled = 1 }
        $filled = [Math]::Min($barWidth, [Math]::Max(0, $filled))
        $bar = ('{0}{1}' -f ([string]::new($fillChar, $filled)), ([string]::new($emptyChar, $barWidth - $filled)))
        $color = if ($Highlight) { [ConsoleColor]::Green } else { [ConsoleColor]::Gray }
        $suffix = if ($Highlight) { ' *' } else { '' }
        $valStr = $ValueMs.ToString('0.0', [Globalization.CultureInfo]::InvariantCulture)
        $line = ('  {0,-11} [{1}] {2,5} ms{3}' -f $Label, $bar, $valStr, $suffix)
    }

    if (Get-Command Write-Line -ErrorAction SilentlyContinue) {
        Write-Line $line $color
    } else {
        Write-Host (ConvertTo-UiSafeString $line) -ForegroundColor $color
    }
}

function Ensure-NetBoostConsoleSpinnerType {
    if (-not ('NetBoost.ConsoleSpinner' -as [type])) {
        $spinnerPath = Join-Path $PSScriptRoot '..\native\NetBoost.ConsoleSpinner.cs'
        Add-Type -Path $spinnerPath -ErrorAction Stop
    }
}

function Start-UiActivity {
    param(
        [string]$Label,
        [int]$Total = 0,
        [switch]$QuietWhenRedirected
    )

    Clear-UiInteractiveLine
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $interactive = Test-NetBoostInteractiveConsole
    $spinner = $null
    $safeLabel = ConvertTo-UiSafeString $Label

    if ($interactive) {
        try {
            Ensure-NetBoostConsoleSpinnerType
            $spinner = [NetBoost.ConsoleSpinner]::new($safeLabel, (Test-NetBoostUnicodeConsole), $Total)
        } catch {
            $spinner = $null
        }
    } elseif (-not $QuietWhenRedirected) {
        if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
            Write-Status Info $Label
        } else {
            Write-Host "  [INFO] $safeLabel" -ForegroundColor Cyan
        }
    }

    return [pscustomobject]@{
        Spinner             = $spinner
        Stopwatch           = $sw
        Label               = $Label
        Interactive         = $interactive
        QuietWhenRedirected = [bool]$QuietWhenRedirected
        Completed           = $false
    }
}

function Update-UiActivity {
    param(
        $Handle,
        [string]$Label = $null,
        [int]$Current = -1,
        [int]$Total = -1
    )

    if ($null -eq $Handle -or $Handle.Completed -or $null -eq $Handle.Spinner) { return }
    $hasLabel = $PSBoundParameters.ContainsKey('Label') -and $null -ne $Label
    $safeLabel = if ($hasLabel) { ConvertTo-UiSafeString $Label } else { $null }

    if ($Current -ge 0 -or $Total -ge 0) {
        $nextCurrent = if ($Current -ge 0) { $Current } else { 0 }
        $Handle.Spinner.UpdateProgress($nextCurrent, $Total, $safeLabel)
    } elseif ($hasLabel) {
        $Handle.Spinner.Update($safeLabel)
    }
}

function Complete-UiActivity {
    param(
        $Handle,
        [ValidateSet('Clear', 'Ok', 'Warning', 'Error')]
        [string]$Status = 'Clear',
        [string]$Message = '',
        [switch]$ShowElapsed
    )

    if ($null -eq $Handle -or $Handle.Completed) { return }
    $Handle.Completed = $true

    if ($null -ne $Handle.Spinner) {
        try { $Handle.Spinner.Stop() } catch {}
        try { $Handle.Spinner.Dispose() } catch {}
        $Handle.Spinner = $null
    }
    if ($null -ne $Handle.Stopwatch -and $Handle.Stopwatch.IsRunning) {
        $Handle.Stopwatch.Stop()
    }

    if ($Status -eq 'Clear') { return }

    $finalMessage = if (-not [string]::IsNullOrWhiteSpace($Message)) { $Message } else { $Handle.Label }
    if ($ShowElapsed -and $null -ne $Handle.Stopwatch) {
        $elapsedText = Format-UiElapsed $Handle.Stopwatch.Elapsed.TotalSeconds
        $finalMessage = '{0} ({1})' -f $finalMessage, $elapsedText
    }

    if (Get-Command Write-Status -ErrorAction SilentlyContinue) {
        Write-Status $Status $finalMessage
    } else {
        $prefix = switch ($Status) {
            'Ok'      { '[OK] '; break }
            'Warning' { '[!] '; break }
            'Error'   { '[ERR] '; break }
            default   { '[INFO] ' }
        }
        $color = switch ($Status) {
            'Ok'      { [ConsoleColor]::Green; break }
            'Warning' { [ConsoleColor]::Yellow; break }
            'Error'   { [ConsoleColor]::Red; break }
            default   { [ConsoleColor]::Gray }
        }
        Write-Host ("  {0}{1}" -f $prefix, (ConvertTo-UiSafeString $finalMessage)) -ForegroundColor $color
    }
}

function Invoke-UiActivity {
    param(
        [string]$Label,
        [Parameter(Mandatory = $true)]
        [scriptblock]$Action,
        [string]$SuccessMessage = '',
        [switch]$ClearOnSuccess,
        [switch]$QuietWhenRedirected,
        [int]$Total = 0
    )

    $handle = Start-UiActivity -Label $Label -Total $Total -QuietWhenRedirected:$QuietWhenRedirected
    $failed = $false
    $result = $null
    try {
        $result = & $Action
        if ($ClearOnSuccess) {
            Complete-UiActivity -Handle $handle -Status Clear
        } else {
            $okMsg = if (-not [string]::IsNullOrWhiteSpace($SuccessMessage)) { $SuccessMessage } else { $Label }
            Complete-UiActivity -Handle $handle -Status Ok -Message $okMsg -ShowElapsed
        }
        if ($null -ne $result) { return $result }
    } catch {
        $failed = $true
        Complete-UiActivity -Handle $handle -Status Error -Message $_.Exception.Message
        throw
    } finally {
        if (-not $failed -and -not $handle.Completed) {
            Complete-UiActivity -Handle $handle -Status Clear
        }
    }
}

function Invoke-UiInteractiveScanTick {
    param(
        [string]$Text,
        [int]$Tick = 0
    )

    if (-not (Test-NetBoostInteractiveConsole)) { return }
    $useUnicode = Test-NetBoostUnicodeConsole
    $frames = if ($useUnicode) {
        @([char]0x280B, [char]0x2819, [char]0x2839, [char]0x2838, [char]0x283C, [char]0x2834, [char]0x2826, [char]0x2827, [char]0x2807, [char]0x280F)
    } else {
        @('|', '/', '-', '\')
    }
    $frame = $frames[[Math]::Abs($Tick) % $frames.Count]
    $safe = ConvertTo-UiSafeString $Text
    $maxWidth = 80
    try {
        if ([Console]::BufferWidth -gt 1) { $maxWidth = [Console]::BufferWidth - 1 }
    } catch {}
    $maxWidth = [Math]::Max(20, $maxWidth)
    $line = "  $frame $safe"
    if ($line.Length -gt $maxWidth) {
        $line = $line.Substring(0, $maxWidth - 3) + '...'
    }
    $pad = if ($script:UiInteractiveLastLength -gt $line.Length) { ' ' * ($script:UiInteractiveLastLength - $line.Length) } else { '' }
    $script:UiInteractiveLastLength = $line.Length
    $script:UiInteractiveLineActive = $true
    try {
        $prevColor = [Console]::ForegroundColor
        [Console]::ForegroundColor = [ConsoleColor]::Cyan
        [Console]::Write("`r$line$pad")
        [Console]::ForegroundColor = $prevColor
    } catch {}
}

function Clear-UiInteractiveLine {
    if (-not $script:UiInteractiveLineActive) { return }
    $width = $script:UiInteractiveLastLength
    $script:UiInteractiveLineActive = $false
    $script:UiInteractiveLastLength = 0
    if ($width -le 0) { return }
    try {
        if (-not [Console]::IsOutputRedirected) {
            [Console]::Write("`r" + (' ' * $width) + "`r")
        }
    } catch {}
}
