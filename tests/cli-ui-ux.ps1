#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$entrypoint = Join-Path $repoRoot 'src\powershell\NetBoost_Command_Center.ps1'
$spinnerPath = Join-Path $repoRoot 'src\native\NetBoost.ConsoleSpinner.cs'
$probePath = Join-Path $repoRoot 'src\native\NetBoost.Ipv4Probe.cs'

. $entrypoint --help | Out-Null
$ErrorActionPreference = 'Stop'

$script:assertions = 0
function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "Assertion failed: $Message" }
    $script:assertions++
}

# 1. C# ConsoleSpinner compilation & deterministic frame formatting
Assert-True (Test-Path -LiteralPath $spinnerPath -PathType Leaf) 'NetBoost.ConsoleSpinner.cs must exist.'
if (-not ('NetBoost.ConsoleSpinner' -as [type])) {
    Add-Type -Path $spinnerPath -ErrorAction Stop
}

$ascii0 = [NetBoost.ConsoleSpinner]::FormatFrame('Scanning temp files', 0, 10, 0.0, 0, $false, 80)
$ascii1 = [NetBoost.ConsoleSpinner]::FormatFrame('Scanning temp files', 5, 10, 1.25, 1, $false, 80)
$ascii2 = [NetBoost.ConsoleSpinner]::FormatFrame('Scanning temp files', 10, 10, 2.5, 2, $false, 80)
Assert-True ($ascii0.StartsWith('  | [------------]   0%')) "ASCII 0% frame mismatch: $ascii0"
Assert-True ($ascii1.StartsWith('  / [######------]  50%')) "ASCII 50% frame mismatch: $ascii1"
Assert-True ($ascii2.StartsWith('  - [############] 100%')) "ASCII 100% frame mismatch: $ascii2"
Assert-True ($ascii1.EndsWith('(1.3s)')) "Elapsed formatting mismatch: $ascii1"

$clampLow = [NetBoost.ConsoleSpinner]::FormatFrame('Clamp low', -5, 10, -1.0, 0, $false, 80)
$clampHigh = [NetBoost.ConsoleSpinner]::FormatFrame('Clamp high', 99, 10, 1.0, 0, $false, 80)
Assert-True ($clampLow -like '*  0%*') 'Negative progress must clamp to 0%.'
Assert-True ($clampHigh -like '*100%*') 'Overflow progress must clamp to 100%.'

$uni0 = [NetBoost.ConsoleSpinner]::FormatFrame('Checking releases', 0, 0, 0.4, 0, $true, 80)
$uni3 = [NetBoost.ConsoleSpinner]::FormatFrame('Checking releases', 0, 0, 0.8, 3, $true, 80)
Assert-True ($uni0 -ne $uni3) 'Indeterminate spinner bar and glyph must animate across ticks.'
Assert-True ($uni0 -match '^\s{2}[^\x00-\x7F] ') 'Unicode frame must use a non-ASCII Braille spinner character.'

$longMsg = "Line1`r`nLine2`t" + ('A' * 120)
$truncated = [NetBoost.ConsoleSpinner]::FormatFrame($longMsg, 3, 10, 3.2, 1, $false, 48)
Assert-True ($truncated.Length -le 48) "Spinner line must never exceed maxWidth ($($truncated.Length) > 48)."
Assert-True ($truncated -notmatch '[\r\n\t]') 'Spinner frame must sanitize control characters to a single line.'
Assert-True ($truncated.Contains('...')) 'Overlong message must be truncated cleanly with ellipsis.'

# 2. PowerShell UI progress bar and elapsed formatters
$barAscii = Format-UiProgressBar -Current 2 -Total 4 -Width 10
$barUni = Format-UiProgressBar -Current 1 -Total 2 -Width 10 -Unicode
Assert-True ($barAscii -eq '[#####-----]  50%') "Unexpected ASCII progress bar: $barAscii"
Assert-True ($barUni -eq ("[$([string]::new([char]0x2588, 5))$([string]::new([char]0x2591, 5))]  50%")) "Unexpected Unicode progress bar: $barUni"
Assert-True ((Format-UiElapsed -Seconds -2.0) -eq '0.00s') 'Negative elapsed must clamp to 0.00s.'
Assert-True ((Format-UiElapsed -Seconds 0.425) -eq '0.43s') 'Sub-10s elapsed must format to two decimals.'
Assert-True ((Format-UiElapsed -Seconds 12.34) -eq '12.3s') '10-60s elapsed must format to one decimal.'
Assert-True ((Format-UiElapsed -Seconds 125.0) -eq '2m 05s') '>=60s elapsed must format as minutes and seconds.'

# 3. Non-interactive Start-UiActivity / Update-UiActivity / Complete-UiActivity / Invoke-UiActivity
Assert-True (-not (Test-NetBoostInteractiveConsole)) 'Redirected test host must report non-interactive console.'
$captured = [Collections.Generic.List[string]]::new()
& {
    function Write-Line { param([string]$Text = '', $Color = 'Gray') $script:captured.Add($Text) }

    $silentAct = Start-UiActivity -Label 'Quiet step' -Total 3 -QuietWhenRedirected
    Assert-True ($null -eq $silentAct.Spinner -and -not $silentAct.Interactive) 'Non-interactive activity must not spawn ConsoleSpinner thread.'
    Update-UiActivity -Handle $silentAct -Current 2 -Total 3 -Label 'Still running'
    Complete-UiActivity -Handle $silentAct -Status Clear
    Complete-UiActivity -Handle $silentAct -Status Ok -Message 'Should be ignored on second complete'
    Assert-True ($captured.Count -eq 0) 'QuietWhenRedirected + Clear must emit zero lines.'

    $noisyAct = Start-UiActivity -Label 'Visible step'
    Complete-UiActivity -Handle $noisyAct -Status Ok -Message 'Done step' -ShowElapsed
    Assert-True ($captured.Count -eq 2 -and $captured[0] -match '\[INFO\] Visible step' -and $captured[1] -match '\[OK\] Done step \(\d') 'Explicit non-quiet activity must emit clean Info/Ok lines without carriage returns.'
    Assert-True (@($captured | Where-Object { $_ -match "`r" }).Count -eq 0) 'Non-interactive mode must never leak carriage returns.'

    $scalar = Invoke-UiActivity -Label 'Scalar task' -ClearOnSuccess -QuietWhenRedirected -Action { [pscustomobject]@{ Result = 'value-ok' } }
    Assert-True ($scalar.Result -eq 'value-ok') 'Invoke-UiActivity must preserve scalar return objects.'

    $arr = @(Invoke-UiActivity -Label 'Array task' -ClearOnSuccess -QuietWhenRedirected -Action { @('one', 'two') })
    Assert-True (($arr -join ',') -eq 'one,two') 'Invoke-UiActivity must preserve array return values.'

    $voidOut = @(Invoke-UiActivity -Label 'Void task' -ClearOnSuccess -QuietWhenRedirected -Action { })
    Assert-True ($voidOut.Count -eq 0) 'Invoke-UiActivity must not inject spurious null on void actions.'

    $caught = $false
    try {
        Invoke-UiActivity -Label 'Failing task' -QuietWhenRedirected -Action { throw 'boom-activity' }
    } catch {
        $caught = $_.Exception.Message -eq 'boom-activity'
    }
    Assert-True $caught 'Invoke-UiActivity must rethrow exceptions after completing the error line.'
    Assert-True ($captured[-1] -match '\[LOI\] boom-activity|\[ERR\] boom-activity') 'Invoke-UiActivity must emit an Error line before rethrowing.'

    # Visual comparison bars & headers in both VI and EN + simulated interactive formatting
    $captured.Clear()
    Write-UiComparisonBar -Label 'Google' -ValueMs 12.4 -MaxMs 24.8 -Highlight $true
    Write-UiComparisonBar -Label 'Cloudflare' -ValueMs ([double]::PositiveInfinity) -MaxMs 24.8 -Highlight $false
    Assert-True ($captured[0] -match 'Google.*12\.4 ms \*' -and $captured[1] -match 'Cloudflare.*timeout') 'Comparison bar must format finite and timeout latencies.'

    $origLanguage = $script:Language
    try {
        $script:Language = 'VI'; Initialize-UiText
        $captured.Clear()
        Write-Header
        Write-UiHeader 'Test Header' 'Tools'
        Write-MenuItem '1' $T.Menu1 Green 'AutoDns'
        Write-Section 'Tools' Cyan
        Assert-True (($captured -join "`n") -match 'NetBoost Command Center v1\.2\.2') 'Write-Header must display app version badge.'
        Assert-True (@($captured | Where-Object { $_ -match '\[1\s*\]' }).Count -ge 1) 'Write-MenuItem must format item index.'

        # Simulate Unicode console formatting via helper overrides in child scope
        & {
            function Test-NetBoostInteractiveConsole { $true }
            function Test-NetBoostUnicodeConsole { $true }
            $captured.Clear()
            $script:Language = 'EN'; Initialize-UiText
            Write-Header
            Write-UiHeader 'Unicode Header' 'Network'
            Write-Section 'Network / DNS' Cyan
            $allUni = $captured -join "`n"
            Assert-True ($allUni.Contains([string][char]0x256D) -and $allUni.Contains('[EN |')) 'Unicode header must render box-drawing corners and English status pill.'
        }
    } finally {
        $script:Language = $origLanguage
        Initialize-UiText
    }

    # Verify interactive Switch-UiLanguage updates dictionary and emits confirmation
    $captured.Clear()
    Switch-UiLanguage
    Assert-True ($script:Language -eq 'EN' -and ($captured[-1] -match '\[OK\] Switched interface language to English\.')) 'Switch-UiLanguage must confirm EN switch with [OK].'
    Switch-UiLanguage
    Assert-True ($script:Language -eq 'VI' -and ($captured[-1] -match '\[OK\] Da chuyen giao dien sang Tieng Viet\.')) 'Switch-UiLanguage must confirm VI switch with [OK].'
}

# 4. Ipv4Probe 4-argument callback overload + 3-argument compatibility
if (-not ('NetBoost.Ipv4Probe' -as [type])) {
    Add-Type -Path $probePath -ErrorAction Stop
}
$cbCalls = [Collections.Generic.List[string]]::new()
$callback = [Action[int, int, int]]{
    param($idx, $tot, $rtt)
    $cbCalls.Add("$idx/${tot}:$rtt") | Out-Null
}
$samples4 = [NetBoost.Ipv4Probe]::Measure([ipaddress]'127.0.0.1', [ipaddress]'127.0.0.1', 2, $callback)
Assert-True ($samples4.Count -eq 2 -and $cbCalls.Count -eq 2) '4-argument Ipv4Probe.Measure must invoke callback for every probe.'
Assert-True ($cbCalls[0] -match '^1/2:\d+$' -and $cbCalls[1] -match '^2/2:\d+$') "Unexpected probe callback payloads: $($cbCalls -join ',')"

$samples3 = [NetBoost.Ipv4Probe]::Measure([ipaddress]'127.0.0.1', [ipaddress]'127.0.0.1', 2)
Assert-True ($samples3.Count -eq 2) '3-argument Ipv4Probe.Measure overload must remain compatible.'

# 5. Sub-center UI integration smoke checks (Network Throttle & CS2 labels)
$ntEn = & { $Language = 'EN'; Get-NetBoostNetworkThrottleText }
$ntVi = & { $Language = 'VI'; Get-NetBoostNetworkThrottleText }
Assert-True (-not [string]::IsNullOrWhiteSpace($ntEn.HealthLabel) -and -not [string]::IsNullOrWhiteSpace($ntVi.HealthLabel)) 'Network Throttle center must localize HealthLabel.'
$csEn = & { $Language = 'EN'; Get-NetBoostCS2Text }
$csVi = & { $Language = 'VI'; Get-NetBoostCS2Text }
Assert-True (-not [string]::IsNullOrWhiteSpace($csEn.BusyApply) -and -not [string]::IsNullOrWhiteSpace($csVi.BusyApply)) 'CS2 center must localize activity labels.'

[pscustomobject]@{
    ok = $true
    assertions = $script:assertions
    spinnerVerified = $true
    probeCallbackVerified = $true
    nonInteractiveSafe = $true
} | ConvertTo-Json
