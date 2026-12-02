#Requires -Version 5.1
$ErrorActionPreference = 'Continue'
try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
    [Console]::InputEncoding = [System.Text.UTF8Encoding]::new()
} catch {}

$AppName = 'NetBoost Command Center'
$AppVersion = '1.3.0'
$TaskName = 'NetBoost Auto DNS Optimizer'
$ScriptPath = $PSCommandPath
$RawArgs = @($args)
$UseFancyUi = $false
$UseAsciiUi = -not $UseFancyUi
$script:CleanupRunStats = $null

# Global Language Configuration (VI: Vietnamese without accents, EN: English)
$Language = 'VI'

# Rapid command-line argument scanning for dynamic language selection
for ($i = 0; $i -lt $RawArgs.Count; $i++) {
    $arg = ([string]$RawArgs[$i]).ToLowerInvariant()
    if ($arg -eq '--lang' -or $arg -eq '-lang') {
        if ($i + 1 -lt $RawArgs.Count) {
            $val = ([string]$RawArgs[$i + 1]).ToUpperInvariant()
            if ($val -eq 'EN' -or $val -eq 'VI') {
                $Language = $val
            }
        }
    }
}

# Translation Dictionary (Localizations strictly in clean, accentless strings)
function Initialize-UiText {
    $script:T = @{}
    $T = $script:T
    if ($Language -eq 'EN') {
        $T.HeaderSubtitle = "Quick view: dashboard does not auto-run, view it by selecting option 15."
        $T.NetworkSec     = "Network / DNS"
        $T.CleanupSec     = "Cleanup"
        $T.ToolsSec       = "Tools"
        $T.PromptChoice   = "Select option"
        $T.InvalidChoice  = "Invalid option."
        $T.ActionFailed   = "Operation failed"
        $T.InvalidArgument = "Unsupported command-line option(s): {0}"
        $T.PressAnyKey    = "Press any key to return to menu..."

        # Menu Items
        $T.Menu1  = "Auto-select lowest ping DNS right now"
        $T.Menu2  = "Force Google DNS (8.8.8.8 / 8.8.4.4)"
        $T.Menu3  = "Force Cloudflare DNS (1.1.1.1 / 1.0.0.1)"
        $T.Menu4  = "View current DNS status"
        $T.Menu5  = "Create scheduled task for Auto DNS at logon"
        $T.Menu6  = "Remove scheduled task for Auto DNS"
        $T.Menu7  = "Flush DNS cache"
        $T.Menu8  = "Reset DNS to DHCP/Auto"
        $T.Menu9  = "Open CLI Cleanup Center (Safe / Advanced)"
        $T.Menu10 = "Clean Windows & User Temp files older than 24 hours"
        $T.Menu11 = "Clean Game & Graphics cache"
        $T.Menu12 = "Clean basic Windows system cache"
        $T.Menu13 = "Empty Recycle Bin (confirmation required)"
        $T.Menu14 = "Open Chris Titus WinUtil"
        $T.Menu15 = "View telemetry Dashboard"
        $T.Menu16 = "Switch interface language to Vietnamese"
        $T.Menu18 = "Manage Mole CLI (install / open / update / uninstall)"
        $T.Menu19 = "Manage Win11Debloat (download / open / update / remove)"
        $T.Menu20 = "Audit & optimize Windows network throttling"
        $T.Menu21 = "CS2 preparation (Windows / NVIDIA / Discord / restore)"
        $T.Menu0  = "Exit program"

        # Task Outputs & Alerts
        $T.AdminRequired  = "Administrator privileges required. Relaunching..."
        $T.NoAdapter      = "No online network adapter found."
        $T.NoProbeAddress = "The selected adapter has no preferred IPv4 source address."
        $T.AdapterChanged = "The measured adapter is no longer available. Run Auto DNS again."
        $T.CliOneAction   = "Choose one action per command."
        $T.DnsStatusHead  = "DNS STATUS"
        $T.DnsStatusAuto  = "DHCP/Auto or no IPv4 DNS configured"
        $T.CardAdapter    = "Adapter"
        $T.CardStatus     = "Status"
        $T.CardDns        = "DNS IPv4"
        $T.CardTask       = "Auto DNS Task"
        $T.CardRuntime    = "Environment"
        $T.CardTime       = "Time"

        $T.PingTestStart  = "Pinging 6 samples each. Lowest average will be set."
        $T.PingTimeout    = "timeout / no ping samples"
        $T.PingFailBoth   = "Both Google and Cloudflare timed out. DNS unmodified."
        $T.DnsWin         = "{0} is faster: {1} ms vs {2} ms"
        $T.DnsTie         = "Both providers tied at {0} ms. Keeping current DNS."

        $T.ApplyDns       = "Applying DNS configuration for: {0}"
        $T.ApplyProvider  = "Provider"
        $T.ApplyDone      = "DNS successfully updated and cache flushed."
        $T.ResetDns       = "Resetting DNS configuration for: {0}"
        $T.ResetDone      = "DNS successfully reset to DHCP/Auto and cache flushed."

        $T.TaskCreated    = "Scheduled task created: {0} (delayed 30s at logon)"
        $T.TaskNoTask     = "No scheduled Auto DNS task exists to remove."
        $T.TaskRemoved    = "Scheduled task successfully removed: {0}"

        $T.WinUtilWarn    = "WARNING: This will download and run winutil from GitHub."
        $T.WinUtilSource  = "Source: https://github.com/ChrisTitusTech/winutil"
        $T.ConfirmPrompt  = "Continue? Enter y to confirm (y/n)"
        $T.ActionSkipped  = "Operation skipped."
        $T.OpeningWinUtil = "Opening Chris Titus WinUtil..."

        $T.CleanRunHead   = "Cleaning: {0}"
        $T.CleanTarget    = "Target {0}/{1} - {2}"
        $T.CleanScan      = "Scanning {0} | files checked {1} | folders checked {2} | files deleted {3} | {4}s"
        $T.CleanScanError = "Could not scan this folder."
        $T.CleanAccessDenied = "Could not scan this folder (access denied or unreadable)."
        $T.CleanEmptyDirs = "Checking empty folders in {0} | remaining {1} | folders deleted {2} | {3}s"
        $T.CleanNoPaths   = "No matching folder was found."
        $T.CleanRunEnd    = "Finished processing {0} targets."
        $T.CleanFolderNotFound = "Folder not found: {0}"
        $T.CleanSummary   = "CLEANUP SUMMARY: {0}"
        $T.CleanFilesChecked = "Files checked"
        $T.CleanDirsChecked  = "Folders checked"
        $T.CleanFilesPreserved = "Files kept by policy"
        $T.CleanFilesDel  = "Files deleted"
        $T.CleanDirsDel   = "Folders deleted"
        $T.CleanFilesLock = "Files skipped due to errors"
        $T.CleanDirsLock  = "Folders skipped due to errors"
        $T.CleanGroupSummary = "Group totals: checked {0} files, {1} folders | deleted {2} files, {3} folders | kept {4} | skipped/errors {5} files, {6} folders | targets with warnings: {7}"
        $T.NotMeasurable  = "cannot measure"

        $T.CleanRecycleBin = "EMPTYING RECYCLE BIN"
        $T.CleanBinDone   = "Recycle Bin successfully emptied."
        $T.CleanBinEmpty  = "Recycle Bin is empty or some items are locked."

        $T.DashHead       = "NETBOOST DASHBOARD"

        $T.CliCleanupTitle = "CLI CLEANUP CENTER"
        $T.CliCleanupSafe = "SAFE CLEANUP"
        $T.CliCleanupConfirmed = "CONFIRMATION REQUIRED"
        $T.CliCleanupAdvanced = "ADVANCED CLEANUP"
        $T.CliCleanupBack = "Back to main menu"
        $T.CliCleanupScope = "Scope"
        $T.CliCleanupRisk = "Risk"
        $T.CliCleanupRetention = "Retention"
        $T.CliCleanupRiskLow = "Low"
        $T.CliCleanupRiskMedium = "Medium"
        $T.CliCleanupRiskHigh = "High"
        $T.CliCleanupRetentionPolicy = "Per-target safe policy"
        $T.CliCleanupRetention24Hours = "Preserves files newer than 24 hours"
        $T.CliCleanupRetention30Days = "Preserves .pf files newer than 30 days"
        $T.CliCleanupNoAgeRule = "No age filter; target-specific supported action"
        $T.CliCleanupYesPrompt = "Continue? Enter y to confirm (y/n)"
        $T.CliCleanupAdvancedPrompt = "Type CONFIRM exactly to continue"
        $T.CliCleanupFailed = "Cleanup action failed"
        $T.CliCleanupAction1 = "User & Windows Temp files (>24 hours)"
        $T.CliCleanupAction2 = "Game & Graphics caches"
        $T.CliCleanupAction3 = "Basic Windows caches"
        $T.CliCleanupAction4 = "Run recommended safe cleanup"
        $T.CliCleanupAction5 = "Application crash dumps"
        $T.CliCleanupAction6 = "Empty Recycle Bin"
        $T.CliCleanupAction7 = "Windows Component Store (DISM)"
        $T.CliCleanupAction8 = "Windows Update downloads"
        $T.CliCleanupAction9 = "Old Windows Prefetch files (.pf >30 days)"
        $T.CliCleanupDescription1 = "Deletes only User and Windows temporary files older than 24 hours."
        $T.CliCleanupDescription2 = "Deletes rebuildable DirectX, NVIDIA, and discovered Steam shader caches."
        $T.CliCleanupDescription3 = "Deletes thumbnails, INetCache, Delivery Optimization, Font Cache, and old Windows Error Reports."
        $T.CliCleanupDescription4 = "Runs actions 1, 2, and 3 only; excludes Recycle Bin, crash dumps, and every advanced target."
        $T.CliCleanupDescription5 = "Removes application crash evidence; keep it when diagnosing a crash."
        $T.CliCleanupDescription6 = "Permanently removes the current contents of Windows Recycle Bin."
        $T.CliCleanupDescription7 = "Uses DISM /StartComponentCleanup; ResetBase is never used."
        $T.CliCleanupDescription8 = "Clears only SoftwareDistribution\Download and restores the original Windows Update service states."
        $T.CliCleanupDescription9 = "Deletes only .pf files older than 30 days; ReadyBoot and Layout.ini are preserved."

        $T.UiResolvingAdapter   = "Scanning active network adapters..."
        $T.UiLoadingDash        = "Collecting system, DNS, and task telemetry..."
        $T.UiApplyingDns        = "Applying DNS settings to {0}..."
        $T.UiResettingDns       = "Resetting DNS to DHCP/Auto on {0}..."
        $T.UiCreatingTask       = "Registering Auto DNS scheduled task..."
        $T.UiRemovingTask       = "Removing Auto DNS scheduled task..."
        $T.UiFlushingDns        = "Flushing Windows DNS resolver cache..."
        $T.UiCheckingThrottle   = "Scanning Windows network throttling settings..."
        $T.UiOptimizingThrottle = "Applying network throughput optimizations..."
        $T.UiRevertingThrottle  = "Restoring network settings from backup..."
        $T.UiLaunchingWinUtil   = "Launching Chris Titus WinUtil..."
        $T.UiStoppingServices   = "Temporarily pausing Windows Update services..."
        $T.UiRestoringServices  = "Restoring Windows Update services..."
        $T.UiCleaningDO         = "Cleaning Delivery Optimization cache..."
        $T.UiRunningDism        = "Running DISM Component Store cleanup..."
        $T.UiEmptyingBin        = "Emptying Windows Recycle Bin..."
        $T.UiLanguageSwitched   = "Switched interface language to English."
        $T.UiCleanupElapsed     = "Elapsed time"
    } else {
        # Default: VI (Vietnamese without accents)
        $T.HeaderSubtitle = "Mo nhanh: dashboard khong tu chay, chi xem khi ban chon muc 15."
        $T.NetworkSec     = "Network / DNS"
        $T.CleanupSec     = "Cleanup"
        $T.ToolsSec       = "Tools"
        $T.PromptChoice   = "Chon muc (Select option)"
        $T.InvalidChoice  = "Lua chon khong hop le."
        $T.ActionFailed   = "Thao tac that bai"
        $T.InvalidArgument = "Tham so khong duoc ho tro: {0}"
        $T.PressAnyKey    = "Nhan phim bat ky de quay lai menu..."

        # Menu Items
        $T.Menu1  = "Auto chon DNS ping thap hon ngay bay gio"
        $T.Menu2  = "Ep Google DNS (8.8.8.8 / 8.8.4.4)"
        $T.Menu3  = "Ep Cloudflare DNS (1.1.1.1 / 1.0.0.1)"
        $T.Menu4  = "Xem DNS hien tai"
        $T.Menu5  = "Tao lich auto DNS khi dang nhap"
        $T.Menu6  = "Xoa lich auto DNS"
        $T.Menu7  = "Xoa bo nho dem DNS (Flush DNS)"
        $T.Menu8  = "Dat lai DNS ve DHCP/Auto"
        $T.Menu9  = "Mo Trung tam don dep CLI (An toan / Nang cao)"
        $T.Menu10 = "Don tep tam Windows & Nguoi dung cu hon 24 gio"
        $T.Menu11 = "Don dep bo nho dem Game & Do hoa"
        $T.Menu12 = "Don cache Windows co ban"
        $T.Menu13 = "Lam trong Thung rac (can xac nhan)"
        $T.Menu14 = "Mo Chris Titus WinUtil"
        $T.Menu15 = "Xem bang thong tin (Dashboard)"
        $T.Menu16 = "Switch interface language to English"
        $T.Menu18 = "Quan ly Mole CLI (cai / mo / cap nhat / go cai dat)"
        $T.Menu19 = "Quan ly Win11Debloat (tai / mo / cap nhat / go)"
        $T.Menu20 = "Kiem tra & toi uu bop nghen bang thong Windows"
        $T.Menu21 = "Chuan bi choi CS2 (Windows / NVIDIA / Discord / khoi phuc)"
        $T.Menu0  = "Thoat chuong trinh"

        # Task Outputs & Alerts
        $T.AdminRequired  = "Can quyen Administrator cho tac vu nay. Dang mo lai..."
        $T.NoAdapter      = "Khong tim thay adapter mang dang online."
        $T.NoProbeAddress = "Card mang da chon khong co dia chi IPv4 san sang de do."
        $T.AdapterChanged = "Card mang vua do khong con kha dung. Hay chay lai Auto DNS."
        $T.CliOneAction   = "Chi chon mot tac vu cho moi lenh."
        $T.DnsStatusHead  = "TRANG THAI DNS (DNS STATUS)"
        $T.DnsStatusAuto  = "DHCP/Auto hoac chua co IPv4 DNS"
        $T.CardAdapter    = "Bo chuyen hop"
        $T.CardStatus     = "Trang thai"
        $T.CardDns        = "DNS IPv4"
        $T.CardTask       = "Auto DNS Task"
        $T.CardRuntime    = "Moi truong"
        $T.CardTime       = "Thoi gian"

        $T.PingTestStart  = "Do ping 6 mau moi ben. Ben nao thap hon thi doi ngay."
        $T.PingTimeout    = "timeout / khong co mau ping"
        $T.PingFailBoth   = "Ca Google va Cloudflare deu khong ping duoc. Khong doi DNS."
        $T.DnsWin         = "{0} thap hon: {1} ms vs {2} ms"
        $T.DnsTie         = "Hai ben bang nhau o {0} ms. Giu DNS hien tai."

        $T.ApplyDns       = "Ap dung cau hinh DNS cho: {0}"
        $T.ApplyProvider  = "Nha cung cap"
        $T.ApplyDone      = "Da doi DNS va flush DNS cache thanh cong."
        $T.ResetDns       = "Dat lai DNS cho Adapter: {0}"
        $T.ResetDone      = "Da reset DNS ve DHCP/Auto va flush DNS cache."

        $T.TaskCreated    = "Da tao lich: {0} (cho 30s sau logon de network san sang)"
        $T.TaskNoTask     = "Chua co lich Auto DNS de xoa."
        $T.TaskRemoved    = "Da xoa lich thanh cong: {0}"

        $T.WinUtilWarn    = "CANH BAO: Lenh nay se tai va chay script tu GitHub (winutil)."
        $T.WinUtilSource  = "Nguon: https://github.com/ChrisTitusTech/winutil"
        $T.ConfirmPrompt  = "Tiep tuc? Nhap y de xac nhan (y/n)"
        $T.ActionSkipped  = "Da huy thao tac."
        $T.OpeningWinUtil = "Dang mo Chris Titus WinUtil..."

        $T.CleanRunHead   = "Dang don dep: {0}"
        $T.CleanTarget    = "Muc {0}/{1} - {2}"
        $T.CleanScan      = "Dang quet {0} | da kiem tra {1} tep, {2} thu muc | da xoa {3} tep | {4}s"
        $T.CleanScanError = "Khong the quet thu muc nay."
        $T.CleanAccessDenied = "Khong the quet thu muc nay (khong co quyen doc hoac bi chan)."
        $T.CleanEmptyDirs = "Dang kiem tra thu muc rong trong {0} | con {1} | da xoa {2} thu muc | {3}s"
        $T.CleanNoPaths   = "Khong tim thay thu muc phu hop."
        $T.CleanRunEnd    = "Da xu ly xong {0} muc."
        $T.CleanFolderNotFound = "Khong tim thay thu muc: {0}"
        $T.CleanSummary   = "TOM TAT: {0}"
        $T.CleanFilesChecked = "Tep da kiem tra"
        $T.CleanDirsChecked  = "Thu muc da kiem tra"
        $T.CleanFilesPreserved = "Tep giu lai theo quy tac"
        $T.CleanFilesDel  = "Tep tin da xoa"
        $T.CleanDirsDel   = "Thu muc da xoa"
        $T.CleanFilesLock = "Tep bo qua do loi"
        $T.CleanDirsLock  = "Thu muc bo qua do loi"
        $T.CleanGroupSummary = "Tong ket nhom: kiem tra {0} tep, {1} thu muc | xoa {2} tep, {3} thu muc | giu lai {4} | bo qua/loi {5} tep, {6} thu muc | muc co canh bao: {7}"
        $T.NotMeasurable  = "khong do duoc"

        $T.CleanRecycleBin = "DON DEP THUNG RAC"
        $T.CleanBinDone   = "Da don sach Recycle Bin."
        $T.CleanBinEmpty  = "Recycle Bin trong hoac co muc dang bi khoa."

        $T.DashHead       = "BANG THONG TIN (NETBOOST DASHBOARD)"

        $T.CliCleanupTitle = "TRUNG TAM DON DEP CLI"
        $T.CliCleanupSafe = "DON DEP AN TOAN"
        $T.CliCleanupConfirmed = "CAN XAC NHAN"
        $T.CliCleanupAdvanced = "DON DEP NANG CAO"
        $T.CliCleanupBack = "Quay lai menu chinh"
        $T.CliCleanupScope = "Pham vi"
        $T.CliCleanupRisk = "Muc do rui ro"
        $T.CliCleanupRetention = "Quy tac luu giu"
        $T.CliCleanupRiskLow = "Thap"
        $T.CliCleanupRiskMedium = "Trung binh"
        $T.CliCleanupRiskHigh = "Cao"
        $T.CliCleanupRetentionPolicy = "Theo chinh sach an toan cua tung muc"
        $T.CliCleanupRetention24Hours = "Giu lai tep moi hon 24 gio"
        $T.CliCleanupRetention30Days = "Giu lai tep .pf moi hon 30 ngay"
        $T.CliCleanupNoAgeRule = "Khong loc theo tuoi tep; dung tac vu Windows duoc ho tro"
        $T.CliCleanupYesPrompt = "Tiep tuc? Nhap y de xac nhan (y/n)"
        $T.CliCleanupAdvancedPrompt = "Nhap chinh xac CONFIRM de tiep tuc"
        $T.CliCleanupFailed = "Tac vu don dep that bai"
        $T.CliCleanupAction1 = "Tep tam Nguoi dung & Windows (>24 gio)"
        $T.CliCleanupAction2 = "Cache Game & Do hoa"
        $T.CliCleanupAction3 = "Cache Windows co ban"
        $T.CliCleanupAction4 = "Chay nhom don dep an toan de xuat"
        $T.CliCleanupAction5 = "Crash dumps cua ung dung"
        $T.CliCleanupAction6 = "Lam trong Thung rac"
        $T.CliCleanupAction7 = "Windows Component Store (DISM)"
        $T.CliCleanupAction8 = "Windows Update downloads"
        $T.CliCleanupAction9 = "Windows Prefetch cu (.pf >30 ngay)"
        $T.CliCleanupDescription1 = "Chi xoa tep tam Nguoi dung va Windows cu hon 24 gio."
        $T.CliCleanupDescription2 = "Xoa cache shader DirectX, NVIDIA va Steam da tim thay; Windows/Game co the tao lai."
        $T.CliCleanupDescription3 = "Xoa thumbnail, INetCache, Delivery Optimization, Font Cache va bao cao loi Windows cu."
        $T.CliCleanupDescription4 = "Chi chay muc 1, 2 va 3; khong gom Thung rac, crash dumps hay bat ky muc nang cao nao."
        $T.CliCleanupDescription5 = "Xoa du lieu chan doan loi ung dung; nen giu lai khi dang dieu tra crash."
        $T.CliCleanupDescription6 = "Xoa vinh vien noi dung hien tai trong Thung rac Windows."
        $T.CliCleanupDescription7 = "Dung DISM /StartComponentCleanup; khong bao gio dung ResetBase."
        $T.CliCleanupDescription8 = "Chi don SoftwareDistribution\Download va khoi phuc trang thai dich vu Windows Update ban dau."
        $T.CliCleanupDescription9 = "Chi xoa tep .pf cu hon 30 ngay; giu nguyen ReadyBoot va Layout.ini."

        $T.UiResolvingAdapter   = "Dang quet card mang dang hoat dong..."
        $T.UiLoadingDash        = "Dang thu thap thong tin he thong va DNS..."
        $T.UiApplyingDns        = "Dang ap dung DNS cho {0}..."
        $T.UiResettingDns       = "Dang dat lai DNS ve DHCP/Auto cho {0}..."
        $T.UiCreatingTask       = "Dang dang ky lich tu dong Auto DNS..."
        $T.UiRemovingTask       = "Dang xoa lich tu dong Auto DNS..."
        $T.UiFlushingDns        = "Dang xoa bo nho dem DNS Windows..."
        $T.UiCheckingThrottle   = "Dang kiem tra cac thiet lap bop nghen mang..."
        $T.UiOptimizingThrottle = "Dang ap dung toi uu bang thong mang..."
        $T.UiRevertingThrottle  = "Dang khoi phuc cau hinh mang tu backup..."
        $T.UiLaunchingWinUtil   = "Dang khoi chay Chris Titus WinUtil..."
        $T.UiStoppingServices   = "Dang tam dung dich vu Windows Update..."
        $T.UiRestoringServices  = "Dang khoi phuc trang thai dich vu Windows Update..."
        $T.UiCleaningDO         = "Dang don cache Delivery Optimization..."
        $T.UiRunningDism        = "Dang chay DISM don Component Store (co the mat vai phut)..."
        $T.UiEmptyingBin        = "Dang lam trong Thung rac Windows..."
        $T.UiLanguageSwitched   = "Da chuyen giao dien sang Tieng Viet."
        $T.UiCleanupElapsed     = "Thoi gian xu ly"
    }
}
Initialize-UiText

$Providers = @{
    Google = @{
        Label = 'Google'
        Primary = '8.8.8.8'
        Secondary = '8.8.4.4'
    }
    Cloudflare = @{
        Label = 'Cloudflare'
        Primary = '1.1.1.1'
        Secondary = '1.0.0.1'
    }
}

function Write-Line {
    param(
        [string]$Text = '',
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )
    Write-Host (Convert-UiText $Text) -ForegroundColor $Color
}

$script:NonAsciiRegex = [regex]::new('[^\x00-\x7F]', [Text.RegularExpressions.RegexOptions]::Compiled)

function Convert-UiText {
    param([string]$Text)

    if (-not $UseAsciiUi -or [string]::IsNullOrEmpty($Text) -or -not $script:NonAsciiRegex.IsMatch($Text)) {
        return $Text
    }

    $normalized = $Text.Normalize([Text.NormalizationForm]::FormD)
    $builder = [Text.StringBuilder]::new()

    foreach ($char in $normalized.ToCharArray()) {
        $category = [Globalization.CharUnicodeInfo]::GetUnicodeCategory($char)
        if ($category -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$builder.Append($char)
        }
    }

    return $builder.ToString().
        Replace([string][char]0x0111, 'd').
        Replace([string][char]0x0110, 'D')
}

function Read-UiInput {
    param([string]$Prompt)

    Clear-UiInteractiveLine
    return Read-Host (Convert-UiText $Prompt)
}

. (Join-Path $PSScriptRoot 'NetBoost.Ui.ps1')

function Get-UiIcon {
    param([string]$IconName)

    if (-not $UseFancyUi) {
        switch ($IconName) {
            'Network'      { return '[Net]' }
            'AutoDns'      { return '[Auto]' }
            'Dns'          { return '[DNS]' }
            'Cleanup'      { return '[Clean]' }
            'Tools'        { return '[Tools]' }
            'Ok'           { return '[OK]' }
            'Warning'      { return '[!]' }
            'Error'        { return '[ERR]' }
            'Scan'         { return '[Scan]' }
            'Test'         { return '[Test]' }
            'Reset'        { return '[Reset]' }
            'RecycleBin'   { return '[Bin]' }
            'Adapter'      { return '[Adapter]' }
            'Task'         { return '[Task]' }
            'Runtime'      { return '[Env]' }
            'Arrow'        { return '->' }
            'Bullet'       { return '-' }
            'Header'       { return '===' }
            'AllCache'     { return '[All]' }
            'TempCache'    { return '[Temp]' }
            'GameCache'    { return '[Game]' }
            'SysCache'     { return '[Sys]' }
            'WinUtil'      { return '[Tool]' }
            'Dashboard'    { return '[Dash]' }
            'Exit'         { return '[Exit]' }
            default        { return '' }
        }
    } else {
        switch ($IconName) {
            'Network'      { return '🌐' }
            'AutoDns'      { return '⚡' }
            'Dns'          { return '🧬' }
            'Cleanup'      { return '🧹' }
            'Tools'        { return '🧰' }
            'Ok'           { return '✅' }
            'Warning'      { return '⚠️' }
            'Error'        { return '❌' }
            'Scan'         { return '🔍' }
            'Test'         { return '🧪' }
            'Reset'        { return '🔄' }
            'RecycleBin'   { return '🗑️' }
            'Adapter'      { return '🔌' }
            'Task'         { return '📅' }
            'Runtime'      { return '🚀' }
            'Arrow'        { return '➔' }
            'Bullet'       { return '•' }
            'Header'       { return '✨' }
            'AllCache'     { return '💥' }
            'TempCache'    { return '📁' }
            'GameCache'    { return '🎮' }
            'SysCache'     { return '⚙️' }
            'WinUtil'      { return '🛠️' }
            'Dashboard'    { return '📊' }
            'Exit'         { return '🚪' }
            default        { return '' }
        }
    }
}

function Write-MenuItem {
    param(
        [string]$Number,
        [string]$Text,
        [ConsoleColor]$Color,
        [string]$IconName = ''
    )

    Clear-UiInteractiveLine
    $icon = ''
    if ($UseFancyUi -and $IconName) {
        $icon = "$(Get-UiIcon $IconName) "
    }

    if ($UseFancyUi) {
        Write-Host "  [" -NoNewline -ForegroundColor Gray
        Write-Host ("{0,2}" -f $Number) -NoNewline -ForegroundColor White
        Write-Host "]  " -NoNewline -ForegroundColor Gray
        Write-Line "$icon$Text" $Color
    } elseif (Test-NetBoostInteractiveConsole) {
        $arrow = if (Test-NetBoostUnicodeConsole) { [string][char]0x203A } else { '>' }
        Write-Host "  [" -NoNewline -ForegroundColor DarkGray
        Write-Host ("{0,2}" -f $Number) -NoNewline -ForegroundColor White
        Write-Host "] $arrow " -NoNewline -ForegroundColor DarkCyan
        Write-Line $Text $Color
    } else {
        Write-Line ("  [{0,-2}] {1}" -f $Number, $Text) $Color
    }
}

function Write-UiHeader {
    param(
        [string]$Title,
        [string]$IconName = ''
    )

    Clear-UiInteractiveLine
    if ($UseFancyUi) {
        $icon = ''
        if ($IconName) {
            $icon = "$(Get-UiIcon $IconName) "
        }
        Write-Line '════════════════════════════════════════════════════════════════════' Cyan
        Write-Line "  $icon$Title" White
        Write-Line '════════════════════════════════════════════════════════════════════' Cyan
    } elseif (Test-NetBoostUnicodeConsole) {
        $innerWidth = 66
        $safeTitle = ConvertTo-UiSafeString $Title
        if ($safeTitle.Length -gt ($innerWidth - 2)) {
            $safeTitle = $safeTitle.Substring(0, $innerWidth - 5) + '...'
        }
        $top = ([char]0x256D) + ([string]::new([char]0x2500, $innerWidth + 2)) + ([char]0x256E)
        $bot = ([char]0x2570) + ([string]::new([char]0x2500, $innerWidth + 2)) + ([char]0x256F)
        $bar = [char]0x2502
        Write-Line $top Cyan
        Write-Line ("{0} {1,-$innerWidth} {0}" -f $bar, $safeTitle) White
        Write-Line $bot Cyan
    } else {
        Write-Line '+--------------------------------------------------------------------+' Cyan
        Write-Line ("| {0,-66} |" -f $Title) White
        Write-Line '+--------------------------------------------------------------------+' Cyan
    }
}

function Write-Status {
    param(
        [ValidateSet('Ok', 'Warning', 'Error', 'Info', 'Test', 'Reset', 'Scan')]
        [string]$Type,
        [string]$Text,
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )

    $icon = ''
    $prefix = ''
    if ($UseFancyUi) {
        switch ($Type) {
            'Ok'       { $icon = "$(Get-UiIcon Ok) "; $Color = [ConsoleColor]::Green }
            'Warning'  { $icon = "$(Get-UiIcon Warning) "; $Color = [ConsoleColor]::Yellow }
            'Error'    { $icon = "$(Get-UiIcon Error) "; $Color = [ConsoleColor]::Red }
            'Info'     { $icon = "💡 "; $Color = [ConsoleColor]::Cyan }
            'Test'     { $icon = "$(Get-UiIcon Test) "; $Color = [ConsoleColor]::Magenta }
            'Reset'    { $icon = "$(Get-UiIcon Reset) "; $Color = [ConsoleColor]::DarkCyan }
            'Scan'     { $icon = "$(Get-UiIcon Scan) "; $Color = [ConsoleColor]::Blue }
        }
        Write-Line "  $icon$Text" $Color
    } else {
        switch ($Type) {
            'Ok'       { $prefix = '[OK] '; $Color = [ConsoleColor]::Green }
            'Warning'  { $prefix = '[!] '; $Color = [ConsoleColor]::Yellow }
            'Error'    { $prefix = if ($Language -eq 'EN') { '[ERR] ' } else { '[LOI] ' }; $Color = [ConsoleColor]::Red }
            'Info'     { $prefix = '[INFO] '; $Color = [ConsoleColor]::Cyan }
            'Test'     { $prefix = '[TEST] '; $Color = [ConsoleColor]::Yellow }
            'Reset'    { $prefix = '[RESET] '; $Color = [ConsoleColor]::DarkCyan }
            'Scan'     { $prefix = '[SCAN] '; $Color = [ConsoleColor]::Blue }
        }
        Write-Line "  $prefix$Text" $Color
    }
}

function Write-CardLine {
    param(
        [string]$IconName,
        [string]$Label,
        [string]$Value,
        [ConsoleColor]$ValueColor = [ConsoleColor]::White
    )

    if ($UseFancyUi) {
        $icon = "$(Get-UiIcon $IconName) "
        Write-Host "  $icon" -NoNewline
        Write-Host ("{0,-15}: " -f $Label) -ForegroundColor Gray -NoNewline
        Write-Line "$Value" $ValueColor
    } else {
        Write-Line ("  {0,-15}: {1}" -f $Label, $Value) $ValueColor
    }
}

function Write-Header {
    Clear-UiInteractiveLine
    try { Clear-Host } catch {}
    if ($UseFancyUi) {
        Write-Line '====================================================================' Cyan
        Write-Line '   🚀  N E T B O O S T   C O M M A N D   C E N T E R  🚀' White
        Write-Line '====================================================================' Cyan
        Write-Line "  💡 $($T.HeaderSubtitle)" DarkGray
        Write-Line ''
    } elseif (Test-NetBoostUnicodeConsole) {
        $innerWidth = 68
        $top = ([char]0x256D) + ([string]::new([char]0x2500, $innerWidth)) + ([char]0x256E)
        $bot = ([char]0x2570) + ([string]::new([char]0x2500, $innerWidth)) + ([char]0x256F)
        $bar = [char]0x2502
        $privBadge = if (Is-Admin) { 'Admin' } else { 'Standard' }
        $metaLine = ('NETBOOST COMMAND CENTER v{0}' -f $AppVersion)
        $pill = ('[{0} | {1}]' -f $Language, $privBadge)
        $titleRow = ('  {0,-42}{1,22}  ' -f $metaLine, $pill)
        Write-Line $top Cyan
        Write-Line ("{0}{1,-$innerWidth}{0}" -f $bar, $titleRow) White
        Write-Line $bot Cyan
        Write-Line "  $($T.HeaderSubtitle)" DarkGray
        Write-Line ''
    } else {
        Write-Line '+--------------------------------------------------------------------+' Cyan
        Write-Line ("| NetBoost Command Center v{0,-12} [{1} | {2,-8}]               |" -f $AppVersion, $Language, $(if (Is-Admin) { 'Admin' } else { 'User' })) White
        Write-Line '+--------------------------------------------------------------------+' Cyan
        Write-Line "  $($T.HeaderSubtitle)" DarkGray
        Write-Line ''
    }
}

function Write-Section {
    param([string]$Title, [ConsoleColor]$Color)
    Clear-UiInteractiveLine
    Write-Line ''

    $displayTitle = $Title
    if ($Title -eq 'Network / DNS') { $displayTitle = $T.NetworkSec }
    elseif ($Title -eq 'Cleanup') { $displayTitle = $T.CleanupSec }
    elseif ($Title -eq 'Tools') { $displayTitle = $T.ToolsSec }

    if ($UseFancyUi) {
        $icon = ''
        if ($Title -match 'Network') { $icon = "$(Get-UiIcon Network) " }
        elseif ($Title -match 'Cleanup') { $icon = "$(Get-UiIcon Cleanup) " }
        elseif ($Title -match 'Tools') { $icon = "$(Get-UiIcon Tools) " }
        Write-Line ("  $icon{0}" -f $displayTitle.ToUpperInvariant()) $Color
    } elseif (Test-NetBoostUnicodeConsole) {
        $accent = [string]::new([char]0x2500, 2)
        $tailLen = [Math]::Max(4, 58 - $displayTitle.Length)
        $tail = [string]::new([char]0x2500, $tailLen)
        Write-Line ("  {0} {1} {2}" -f $accent, $displayTitle.ToUpperInvariant(), $tail) $Color
    } else {
        Write-Line ("  {0}" -f $displayTitle.ToUpperInvariant()) $Color
    }
}

function Pause-Back {
    Clear-UiInteractiveLine
    Write-Line ''
    if (Test-NetBoostInteractiveConsole) {
        Write-UiDivider -Color DarkGray
    }
    if ($UseFancyUi) {
        Write-Line "  💡 $($T.PressAnyKey)" Green
    } else {
        Write-Line "  [READY] $($T.PressAnyKey)" Green
    }
    try { [void][Console]::ReadKey($true) }
    catch { Start-Sleep -Seconds 2 }
}

function ConvertTo-WindowsArgument {
    param([AllowNull()][string]$Value)

    if ($null -eq $Value) { $Value = '' }
    if ($Value.Length -eq 0) { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }

    $sb = [Text.StringBuilder]::new($Value.Length + 2)
    [void]$sb.Append('"')
    $backslashes = 0
    foreach ($ch in $Value.ToCharArray()) {
        if ($ch -eq '\') {
            $backslashes++
            continue
        }
        if ($ch -eq '"') {
            [void]$sb.Append('\', ($backslashes * 2) + 1)
            [void]$sb.Append('"')
            $backslashes = 0
            continue
        }
        if ($backslashes -gt 0) {
            [void]$sb.Append('\', $backslashes)
            $backslashes = 0
        }
        [void]$sb.Append($ch)
    }
    if ($backslashes -gt 0) {
        [void]$sb.Append('\', $backslashes * 2)
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Is-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Ensure-Admin {
    if (Is-Admin) { return }
    Write-Status Warning $T.AdminRequired
    $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $fullArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ScriptPath) + @($RawArgs)
    $encodedArgs = ($fullArgs | ForEach-Object { ConvertTo-WindowsArgument $_ }) -join ' '
    $workDir = try { (Get-Location).Path } catch { $PSScriptRoot }
    if ([string]::IsNullOrWhiteSpace($workDir)) { $workDir = $PSScriptRoot }
    try {
        $proc = Start-Process -FilePath $powerShellExe -ArgumentList $encodedArgs -WorkingDirectory $workDir -Verb RunAs -PassThru -Wait -ErrorAction Stop
        if ($null -ne $proc) {
            $code = $proc.ExitCode
            $proc.Dispose()
            exit $code
        }
        exit 0
    } catch {
        $ex = $_.Exception
        while ($null -ne $ex) {
            if ($ex -is [System.ComponentModel.Win32Exception] -and $ex.NativeErrorCode -eq 1223) {
                exit 1223
            }
            $ex = $ex.InnerException
        }
        Write-Status Error $_.Exception.Message
        exit 1
    }
}

function Get-PreferredIpv4SourceAddress {
    param([int]$InterfaceIndex)

    return (Get-NetIPAddress -InterfaceIndex $InterfaceIndex -AddressFamily IPv4 -AddressState Preferred -ErrorAction SilentlyContinue |
        Where-Object { -not $_.SkipAsSource } | Select-Object -First 1 -ExpandProperty IPAddress)
}

function Get-GameAdapter {
    param([switch]$RequireIpv4Source)

    $routes = Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Where-Object { $_.State -ne 'Dead' -and $null -ne $_.InterfaceMetric } |
        Sort-Object @{ Expression = { [long]$_.RouteMetric + [long]$_.InterfaceMetric } }, InterfaceIndex

    $firstUpAdapter = $null
    foreach ($route in $routes) {
        $adapter = Get-NetAdapter -InterfaceIndex $route.InterfaceIndex -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($adapter -and $adapter.Status -eq 'Up') {
            if (-not $RequireIpv4Source) {
                return $adapter
            }
            if ($null -eq $firstUpAdapter) {
                $firstUpAdapter = $adapter
            }
            if (Get-PreferredIpv4SourceAddress -InterfaceIndex $adapter.InterfaceIndex) {
                return $adapter
            }
        }
    }

    if ($null -ne $firstUpAdapter) {
        return $firstUpAdapter
    }

    $candidates = @(Get-NetAdapter -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Status -eq 'Up' -and
            $_.Name -notmatch 'Loopback|Bluetooth|VMware|Virtual|Hyper-V|TAP|Tailscale|WireGuard|VPN'
        })
    if ($RequireIpv4Source) {
        foreach ($candidate in $candidates) {
            if (Get-PreferredIpv4SourceAddress -InterfaceIndex $candidate.InterfaceIndex) {
                return $candidate
            }
        }
    }
    return ($candidates | Select-Object -First 1)
}

function Test-AutoDnsAdapterUnchanged {
    param(
        $Adapter,
        [string]$SourceAddress = ''
    )

    if ($null -eq $Adapter) { return $false }
    $live = Get-NetAdapter -InterfaceIndex $Adapter.InterfaceIndex -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $live -or $live.Status -ne 'Up' -or $live.InterfaceGuid -ne $Adapter.InterfaceGuid) {
        return $false
    }
    if (-not [string]::IsNullOrWhiteSpace($SourceAddress)) {
        $currentIps = @(Get-NetIPAddress -InterfaceIndex $Adapter.InterfaceIndex -AddressFamily IPv4 -AddressState Preferred -ErrorAction SilentlyContinue |
            Where-Object { -not $_.SkipAsSource } |
            ForEach-Object { [string]$_.IPAddress })
        if ($currentIps -notcontains $SourceAddress) {
            return $false
        }
    }
    return $true
}

function Get-CurrentDnsText {
    param([int]$InterfaceIndex)

    $dns = Get-DnsClientServerAddress -InterfaceIndex $InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
    if ($dns -and $dns.ServerAddresses -and $dns.ServerAddresses.Count -gt 0) {
        return ($dns.ServerAddresses -join ', ')
    }

    return 'DHCP/Auto'
}

function Show-DnsStatus {
    $act = Start-UiActivity -Label $T.UiResolvingAdapter -QuietWhenRedirected
    try {
        $adapter = Get-GameAdapter
        $dnsValue = if ($adapter) { Get-CurrentDnsText -InterfaceIndex $adapter.InterfaceIndex } else { '' }
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }

    Write-UiHeader $T.DnsStatusHead 'Network'

    if (-not $adapter) {
        Write-Status Error $T.NoAdapter
        return
    }

    Write-CardLine 'Adapter' $T.CardAdapter ("{0} (Index {1})" -f $adapter.Name, $adapter.InterfaceIndex) White
    Write-CardLine 'Network' $T.CardStatus $adapter.Status White

    if ($dnsValue -match 'DHCP') { $dnsValue = $T.DnsStatusAuto }
    Write-CardLine 'Dns' $T.CardDns $dnsValue Green
    if (Test-NetBoostInteractiveConsole) { Write-UiDivider -Color DarkCyan }
}

function Test-AvgLatency {
    param(
        [string]$Label,
        [string]$Target,
        [int]$Count = 6,
        [Parameter(Mandatory)][ipaddress]$SourceAddress
    )

    if (-not ('NetBoost.Ipv4Probe' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot '..\native\NetBoost.Ipv4Probe.cs') -ErrorAction Stop
    }

    $isInteractive = Test-NetBoostInteractiveConsole
    if ($isInteractive) {
        $probeAct = Start-UiActivity -Label ("{0} ({1})..." -f $Label, $Target) -Total $Count -QuietWhenRedirected
        try {
            $pingTimeoutLabel = $T.PingTimeout
            $onSample = [Action[int, int, int]]{
                param($idx, $tot, $rtt)
                $sampleText = if ($rtt -ge 0) { '{0} ms' -f $rtt } else { $pingTimeoutLabel }
                Update-UiActivity -Handle $probeAct -Current $idx -Total $tot -Label ("{0} ({1}) [{2}/{3}: {4}]" -f $Label, $Target, $idx, $tot, $sampleText)
            }.GetNewClosure()
            $samples = [NetBoost.Ipv4Probe]::Measure($SourceAddress, [ipaddress]$Target, $Count, $onSample)
        } finally {
            Complete-UiActivity -Handle $probeAct -Status Clear
        }
        Write-Host ("  {0,-10} {1,-15} " -f $Label, $Target) -NoNewline -ForegroundColor Gray
    } else {
        if ($UseFancyUi) {
            Write-Host ("  $(Get-UiIcon Test) {0,-10} {1,-15} " -f $Label, $Target) -NoNewline -ForegroundColor Gray
        } else {
            Write-Host ("  {0,-10} {1,-15} " -f $Label, $Target) -NoNewline -ForegroundColor Gray
        }
        $samples = [NetBoost.Ipv4Probe]::Measure($SourceAddress, [ipaddress]$Target, $Count)
    }

    if ($samples.Count -eq 0) {
        Write-Status Error $T.PingTimeout
        return [pscustomobject]@{
            Label = $Label
            Target = $Target
            Average = [double]::PositiveInfinity
            Min = [double]::PositiveInfinity
            Count = 0
            Loss = 100
        }
    }

    $avg = [math]::Round(($samples | Measure-Object -Average).Average, 1)
    $min = [math]::Round(($samples | Measure-Object -Minimum).Minimum, 1)
    $loss = [math]::Round((($Count - $samples.Count) / $Count) * 100, 0)

    if ($UseFancyUi) {
        Write-Line ("⚡ avg {0,5} ms | 📉 min {1,5} ms | 📊 loss {2,3}%" -f $avg, $min, $loss) Green
    } else {
        Write-Line ("avg {0,5} ms | min {1,5} ms | loss {2,3}%" -f $avg, $min, $loss) Green
    }

    return [pscustomobject]@{
        Label = $Label
        Target = $Target
        Average = $avg
        Min = $min
        Count = $samples.Count
        Loss = $loss
    }
}

function Set-DnsProvider {
    param(
        [ValidateSet('Google', 'Cloudflare')]
        [string]$ProviderName,
        $Adapter,
        [string]$SourceAddress = ''
    )

    $script:LastDnsActionSucceeded = $false
    Ensure-Admin
    if ($null -eq $Adapter) {
        $scanAct = Start-UiActivity -Label $T.UiResolvingAdapter -QuietWhenRedirected
        try {
            $Adapter = Get-GameAdapter
        } finally {
            Complete-UiActivity -Handle $scanAct -Status Clear
        }
    } else {
        if (-not (Test-AutoDnsAdapterUnchanged -Adapter $Adapter -SourceAddress $SourceAddress)) {
            Write-Status Warning $T.AdapterChanged
            return
        }
    }
    if (-not $Adapter) {
        Write-Status Error $T.NoAdapter
        return
    }

    $provider = $Providers[$ProviderName]
    $servers = @($provider.Primary, $provider.Secondary)

    if ($UseFancyUi) {
        Write-Status Reset ($T.ApplyDns -f $Adapter.Name)
        Write-Line ("        ⚡ $($T.ApplyProvider): {0}" -f $provider.Label) White
        Write-Line ("        🌐 DNS           : {0}" -f ($servers -join ', ')) White
    } else {
        Write-Line ''
        Write-Line ("[APPLY] Adapter : {0}" -f $Adapter.Name) Cyan
        Write-Line ("        Provider: {0}" -f $provider.Label) White
        Write-Line ("        DNS     : {0}" -f ($servers -join ', ')) White
    }

    $applyAct = Start-UiActivity -Label ($T.UiApplyingDns -f $Adapter.Name) -QuietWhenRedirected
    try {
        Set-DnsClientServerAddress -InterfaceIndex $Adapter.InterfaceIndex -ServerAddresses $servers -ErrorAction Stop
        Clear-DnsClientCache -ErrorAction SilentlyContinue
        $script:LastDnsActionSucceeded = $true
    } finally {
        Complete-UiActivity -Handle $applyAct -Status Clear
    }

    $doneMsg = if (Test-NetBoostInteractiveConsole) { '{0} ({1})' -f $T.ApplyDone, (Format-UiElapsed $applyAct.Stopwatch.Elapsed.TotalSeconds) } else { $T.ApplyDone }
    Write-Status Ok $doneMsg
}

function Reset-DnsToAuto {
    $script:LastDnsActionSucceeded = $false
    Ensure-Admin
    $scanAct = Start-UiActivity -Label $T.UiResolvingAdapter -QuietWhenRedirected
    try {
        $adapter = Get-GameAdapter
    } finally {
        Complete-UiActivity -Handle $scanAct -Status Clear
    }
    if (-not $adapter) {
        Write-Status Error $T.NoAdapter
        return
    }

    if ($UseFancyUi) {
        Write-Status Reset ($T.ResetDns -f $adapter.Name)
    } else {
        Write-Line ''
        Write-Line ('[RESET] Adapter: {0}' -f $adapter.Name) Cyan
    }

    $resetAct = Start-UiActivity -Label ($T.UiResettingDns -f $adapter.Name) -QuietWhenRedirected
    try {
        Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ResetServerAddresses -ErrorAction Stop
        Clear-DnsClientCache -ErrorAction SilentlyContinue
        $script:LastDnsActionSucceeded = $true
    } finally {
        Complete-UiActivity -Handle $resetAct -Status Clear
    }

    $doneMsg = if (Test-NetBoostInteractiveConsole) { '{0} ({1})' -f $T.ResetDone, (Format-UiElapsed $resetAct.Stopwatch.Elapsed.TotalSeconds) } else { $T.ResetDone }
    Write-Status Ok $doneMsg
}

function Invoke-AutoDns {
    $script:LastDnsActionSucceeded = $false
    Ensure-Admin
    $scanAct = Start-UiActivity -Label $T.UiResolvingAdapter -QuietWhenRedirected
    try {
        $adapter = Get-GameAdapter -RequireIpv4Source
        $dnsVal = if ($adapter) { Get-CurrentDnsText -InterfaceIndex $adapter.InterfaceIndex } else { '' }
        $source = if ($adapter) { Get-PreferredIpv4SourceAddress -InterfaceIndex $adapter.InterfaceIndex } else { $null }
    } finally {
        Complete-UiActivity -Handle $scanAct -Status Clear
    }

    if (-not $adapter) {
        Write-Status Error $T.NoAdapter
        return
    }

    Write-UiHeader $T.Menu1 'AutoDns'
    Write-CardLine 'Adapter' $T.CardAdapter ("{0} (Index {1})" -f $adapter.Name, $adapter.InterfaceIndex) White

    if ($dnsVal -match 'DHCP') { $dnsVal = $T.DnsStatusAuto }
    Write-CardLine 'Dns' $T.CardDns $dnsVal White
    Write-Line ''
    Write-Status Test $T.PingTestStart

    if (-not $source) {
        Write-Status Warning $T.NoProbeAddress
        return
    }
    $google = Test-AvgLatency -Label 'Google' -Target $Providers.Google.Primary -SourceAddress $source
    $cloudflare = Test-AvgLatency -Label 'Cloudflare' -Target $Providers.Cloudflare.Primary -SourceAddress $source

    if (-not (Test-AutoDnsAdapterUnchanged -Adapter $adapter -SourceAddress ([string]$source))) {
        Write-Line ''
        Write-Status Warning $T.AdapterChanged
        return
    }

    if ([double]::IsPositiveInfinity($google.Average) -and [double]::IsPositiveInfinity($cloudflare.Average)) {
        Write-Line ''
        Write-Status Error $T.PingFailBoth
        return
    }

    if (Test-NetBoostInteractiveConsole) {
        $finiteVals = @($google.Average, $cloudflare.Average | Where-Object { -not [double]::IsPositiveInfinity($_) })
        if ($finiteVals.Count -gt 0) {
            $maxVal = ($finiteVals | Measure-Object -Maximum).Maximum
            Write-Line ''
            Write-UiComparisonBar -Label 'Google' -ValueMs $google.Average -MaxMs $maxVal -Highlight ($google.Average -le $cloudflare.Average)
            Write-UiComparisonBar -Label 'Cloudflare' -ValueMs $cloudflare.Average -MaxMs $maxVal -Highlight ($cloudflare.Average -le $google.Average)
        }
    }

    Write-Line ''
    if ($google.Average -lt $cloudflare.Average) {
        Write-Status Ok ($T.DnsWin -f 'Google', $google.Average, $cloudflare.Average)
        Set-DnsProvider -ProviderName Google -Adapter $adapter -SourceAddress ([string]$source)
    } elseif ($cloudflare.Average -lt $google.Average) {
        Write-Status Ok ($T.DnsWin -f 'Cloudflare', $cloudflare.Average, $google.Average)
        Set-DnsProvider -ProviderName Cloudflare -Adapter $adapter -SourceAddress ([string]$source)
    } else {
        $script:LastDnsActionSucceeded = $true
        Write-Status Warning ($T.DnsTie -f $google.Average)
    }
}

function Install-AutoDnsTask {
    Ensure-Admin
    $act = Start-UiActivity -Label $T.UiCreatingTask -QuietWhenRedirected
    try {
        $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $taskScriptArg = ConvertTo-WindowsArgument $ScriptPath
        $langParam = if ($Language -eq 'EN') { ' -Lang EN' } else { '' }
        $action = New-ScheduledTaskAction -Execute $powerShellExe -Argument ('-NoProfile -ExecutionPolicy Bypass -File {0} -AutoDns{1}' -f $taskScriptArg, $langParam)
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $trigger.Delay = 'PT30S'
        $userId = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        $principal = New-ScheduledTaskPrincipal -UserId $userId -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

        Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }
    Write-Status Ok ($T.TaskCreated -f $TaskName)
}

function Remove-AutoDnsTask {
    Ensure-Admin
    $act = Start-UiActivity -Label $T.UiRemovingTask -QuietWhenRedirected
    try {
        $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
        if ($task) {
            Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction Stop
        }
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }
    if (-not $task) {
        Write-Status Warning $T.TaskNoTask
        return
    }

    Write-Status Ok ($T.TaskRemoved -f $TaskName)
}

function Flush-Dns {
    Ensure-Admin
    $act = Start-UiActivity -Label $T.UiFlushingDns -QuietWhenRedirected
    try {
        Clear-DnsClientCache -ErrorAction SilentlyContinue
        $flushOutput = (& ipconfig /flushdns 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw "ipconfig /flushdns failed with exit code $LASTEXITCODE."
        }
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }
    if ($flushOutput) { Write-Line $flushOutput Gray }
    if (Test-NetBoostInteractiveConsole) {
        Write-Status Ok ('{0} ({1})' -f $T.UiFlushingDns.TrimEnd('.'), (Format-UiElapsed $act.Stopwatch.Elapsed.TotalSeconds))
    }
}

function Open-ChrisTitus {
    Ensure-Admin
    Write-Line ''
    Write-Status Warning $T.WinUtilWarn
    Write-Line "  $($T.WinUtilSource)" DarkGray
    $confirm = Read-UiInput $T.ConfirmPrompt
    if ($confirm -ne 'y') {
        Write-Status Warning $T.ActionSkipped
        return
    }

    $act = Start-UiActivity -Label $T.UiLaunchingWinUtil -QuietWhenRedirected
    try {
        $powerShellExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        Start-Process -FilePath $powerShellExe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; irm https://christitus.com/win | iex"' -Verb RunAs -ErrorAction Stop
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }
    Write-Status Ok $T.OpeningWinUtil
}

function Get-NormalizedCleanupPath {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $null
    }

    try {
        # Callers pass filesystem paths. A percent sign in a real filename is literal.
        $fullPath = [IO.Path]::GetFullPath($Path)
        $root = [IO.Path]::GetPathRoot($fullPath)
        if ($fullPath.Length -le $root.Length) { return $root }
        return $fullPath.TrimEnd('\', '/')
    } catch {
        return $null
    }
}

function Test-CleanupPhysicalDirectory {
    param(
        [IO.DirectoryInfo]$Directory,
        [string]$StopAtRoot = '',
        [switch]$StopRootNormalized
    )

    try {
        $stopNormalized = if ([string]::IsNullOrWhiteSpace($StopAtRoot)) {
            ''
        } elseif ($StopRootNormalized) {
            $StopAtRoot
        } else {
            Get-NormalizedCleanupPath -Path $StopAtRoot
        }
        while ($null -ne $Directory) {
            $full = $Directory.FullName.TrimEnd('\', '/')
            if ($full.Length -eq 2 -and $full[1] -eq ':') { $full += '\' }
            $attrs = [int][IO.File]::GetAttributes($Directory.FullName)
            if ($attrs -eq -1 -or ($attrs -band [int][IO.FileAttributes]::ReparsePoint) -ne 0) { return $false }
            if ($stopNormalized -and [string]::Equals($full, $stopNormalized, [StringComparison]::OrdinalIgnoreCase)) {
                return $true
            }
            $Directory = $Directory.Parent
        }
        return [string]::IsNullOrEmpty($StopAtRoot)
    } catch { return $false }
}
$script:DefaultTestCleanupPhysicalDirectory = (Get-Command Test-CleanupPhysicalDirectory).ScriptBlock

function Test-SafeCleanupRoot {
    param([string]$Path)

    $fullPath = Get-NormalizedCleanupPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($fullPath) -or -not (Test-Path -LiteralPath $fullPath -PathType Container)) {
        return $false
    }

    if (-not (Test-CleanupPhysicalDirectory ([IO.DirectoryInfo]::new($fullPath)))) {
        return $false
    }

    $driveRoot = Get-NormalizedCleanupPath -Path ([IO.Path]::GetPathRoot($fullPath))
    if ([string]::Equals($fullPath, $driveRoot, [StringComparison]::OrdinalIgnoreCase)) {
        return $false
    }

    $protectedRoots = @($env:USERPROFILE, $env:WINDIR, $env:SystemRoot)
    foreach ($protectedRoot in $protectedRoots) {
        $normalizedProtectedRoot = Get-NormalizedCleanupPath -Path $protectedRoot
        if (-not [string]::IsNullOrWhiteSpace($normalizedProtectedRoot) -and
            [string]::Equals($fullPath, $normalizedProtectedRoot, [StringComparison]::OrdinalIgnoreCase)) {
            return $false
        }
    }

    return $true
}

function Test-CleanupCandidatePath {
    param(
        [string]$Root,
        [string]$Candidate
    )

    $normalizedRoot = Get-NormalizedCleanupPath -Path $Root
    $normalizedCandidate = Get-NormalizedCleanupPath -Path $Candidate
    if ([string]::IsNullOrWhiteSpace($normalizedRoot) -or [string]::IsNullOrWhiteSpace($normalizedCandidate)) {
        return $false
    }

    $rootPrefix = $normalizedRoot + [IO.Path]::DirectorySeparatorChar
    if (-not $normalizedCandidate.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        return $false
    }

    try {
        $attrs = [int][IO.File]::GetAttributes($normalizedCandidate)
        if ($attrs -eq -1 -or ($attrs -band [int][IO.FileAttributes]::ReparsePoint) -ne 0) { return $false }
        return (Test-CleanupPhysicalDirectory ([IO.Directory]::GetParent($normalizedCandidate)))
    } catch {
        return $false
    }
}
$script:DefaultTestCleanupCandidatePath = (Get-Command Test-CleanupCandidatePath).ScriptBlock

function Test-CleanupFileEligible {
    param(
        [IO.FileInfo]$FileInfo,
        [string]$Root,
        [int]$MinAgeMinutes = 0,
        [string[]]$IncludePatterns = @('*'),
        [string[]]$ExcludePathSegments = @()
    )

    if ($null -eq $FileInfo) { return $false }
    $attrs = [int]$FileInfo.Attributes
    if ($attrs -eq -1 -or ($attrs -band [int][IO.FileAttributes]::ReparsePoint) -ne 0) {
        return $false
    }

    if ($MinAgeMinutes -gt 0 -and $FileInfo.LastWriteTimeUtc -ge [datetime]::UtcNow.AddMinutes(-$MinAgeMinutes)) {
        return $false
    }

    if (-not ($IncludePatterns.Count -eq 1 -and $IncludePatterns[0] -eq '*')) {
        $patterns = @($IncludePatterns | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($patterns.Count -gt 0) {
            $matched = $false
            foreach ($pattern in $patterns) {
                if ($FileInfo.Name -like $pattern) {
                    $matched = $true
                    break
                }
            }
            if (-not $matched) { return $false }
        }
    }

    if ($ExcludePathSegments.Count -gt 0) {
        $normalizedRoot = Get-NormalizedCleanupPath -Path $Root
        if (-not [string]::IsNullOrWhiteSpace($normalizedRoot) -and
            $FileInfo.FullName.StartsWith($normalizedRoot, [StringComparison]::OrdinalIgnoreCase)) {
            $pathSegments = $FileInfo.FullName.Substring($normalizedRoot.Length) -split '[\\/]+'
            foreach ($excludedSegment in $ExcludePathSegments) {
                if ($excludedSegment -and $pathSegments -contains $excludedSegment) { return $false }
            }
        }
    }

    if (-not (Test-CleanupCandidatePath -Root $Root -Candidate $FileInfo.FullName)) { return $false }
    return $true
}
$script:DefaultTestCleanupFileEligible = (Get-Command Test-CleanupFileEligible).ScriptBlock

function Remove-FolderContents {
    param(
        [string]$Path,
        [string]$Label,
        [int]$MinAgeMinutes = 0,
        [string[]]$IncludePatterns = @('*'),
        [string[]]$ExcludePathSegments = @(),
        [string]$TargetId = ''
    )

    $filesDeleted = 0
    $dirsDeleted = 0
    $filesFailed = 0
    $dirsFailed = 0
    $filesPreserved = 0

    Write-UiHeader ($T.CleanRunHead -f $Label) 'Cleanup'
    Write-CleanupEvent -Level INFO -TargetId $TargetId -TargetLabel $Label -Path $Path -Message 'Starting cleanup target'

    $rootExists = $false
    try {
        $rootExists = Test-Path -LiteralPath $Path -ErrorAction Stop
    } catch [System.UnauthorizedAccessException] {
        $dirsFailed = 1
        Write-Status Warning (Format-CleanupErrorMessage -Message $_.Exception.Message -Path $Path)
        Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $Path -Message $T.CleanAccessDenied
        Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $Label -Path $Path -Message ("FilesDeleted=0;DirsDeleted=0;SkippedOrFailedFiles=0;SkippedOrFailedDirs=1;FilesChecked=0;DirsChecked=1;ElapsedMs=0;PreservedFiles=0")
        if ($null -ne $script:CleanupRunStats) {
            $script:CleanupRunStats.DirsChecked += 1
            $script:CleanupRunStats.DirsFailed += 1
        }
        return
    }

    if (-not $rootExists) {
        Write-Status Warning ($T.CleanFolderNotFound -f (Format-CleanupLogPath $Path))
        Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $Path -Message 'Cleanup folder not found'
        return
    }

    $normalizedRoot = Get-NormalizedCleanupPath -Path $Path
    try {
        $null = [IO.File]::GetAttributes($normalizedRoot)
    } catch [System.UnauthorizedAccessException] {
        $dirsFailed = 1
        Write-Status Warning (Format-CleanupErrorMessage -Message $_.Exception.Message -Path $Path)
        Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $Path -Message $T.CleanAccessDenied
        Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $Label -Path $Path -Message ("FilesDeleted=0;DirsDeleted=0;SkippedOrFailedFiles=0;SkippedOrFailedDirs=1;FilesChecked=0;DirsChecked=1;ElapsedMs=0;PreservedFiles=0")
        if ($null -ne $script:CleanupRunStats) {
            $script:CleanupRunStats.DirsChecked += 1
            $script:CleanupRunStats.DirsFailed += 1
        }
        return
    }

    if (-not (Test-SafeCleanupRoot -Path $Path)) {
        $message = "Unsafe cleanup root rejected: $Path"
        Write-CleanupEvent -Level ERROR -TargetId $TargetId -TargetLabel $Label -Path $Path -Message $message
        throw $message
    }

    Ensure-Admin

    $timer = [Diagnostics.Stopwatch]::StartNew()
    $heartbeat = [Diagnostics.Stopwatch]::StartNew()
    $filesChecked = 0
    $dirsChecked = 0
    $isInteractive = Test-NetBoostInteractiveConsole
    $scanHeartbeatMs = if ($isInteractive) { 120 } else { 1000 }
    $scanTick = 0
    $showScan = {
        $scanLine = ($T.CleanScan -f $Label, $filesChecked, $dirsChecked, $filesDeleted, [int]$timer.Elapsed.TotalSeconds)
        if ($isInteractive) {
            Invoke-UiInteractiveScanTick -Text $scanLine -Tick $scanTick
            $scanTick++
        } else {
            Write-Line $scanLine Cyan
        }
        $heartbeat.Restart()
    }
    & $showScan

    if (-not ('NetBoost.CleanupDirectory' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot '..\native\NetBoost.CleanupDirectory.cs') -ErrorAction Stop
    }
    $cleanupDirectory = [NetBoost.CleanupDirectory]::new($normalizedRoot)
    try {
        $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
        $emptyCandidates = [Collections.Generic.Stack[string]]::new()
        $removeEmptyDirs = $IncludePatterns.Count -eq 1 -and $IncludePatterns[0] -eq '*'
        $reparseFlag = [int][IO.FileAttributes]::ReparsePoint
        $ageCutoffUtc = if ($MinAgeMinutes -gt 0) { [datetime]::UtcNow.AddMinutes(-$MinAgeMinutes) } else { [datetime]::MaxValue }
        $hasIncludeFilter = -not $removeEmptyDirs
        $effectivePatterns = if ($hasIncludeFilter) { @($IncludePatterns | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) } else { @() }
        $hasExclusions = $ExcludePathSegments.Count -gt 0
        $effectiveExclusions = if ($hasExclusions) { @($ExcludePathSegments | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) } else { @() }
        $useFastEligibility =
            [object]::ReferenceEquals((Get-Command Test-CleanupFileEligible).ScriptBlock, $script:DefaultTestCleanupFileEligible) -and
            [object]::ReferenceEquals((Get-Command Test-CleanupCandidatePath).ScriptBlock, $script:DefaultTestCleanupCandidatePath) -and
            [object]::ReferenceEquals((Get-Command Test-CleanupPhysicalDirectory).ScriptBlock, $script:DefaultTestCleanupPhysicalDirectory)
        $pending.Push([IO.DirectoryInfo]::new($normalizedRoot))
        while ($pending.Count) {
            $directory = $pending.Pop()
            if ($heartbeat.ElapsedMilliseconds -ge $scanHeartbeatMs) { & $showScan }
            try {
                $dirAttrs = [int][IO.File]::GetAttributes($directory.FullName)
            } catch [System.IO.DirectoryNotFoundException], [System.IO.FileNotFoundException] {
                continue
            } catch [System.UnauthorizedAccessException], [System.IO.IOException] {
                $dirsChecked++
                $dirsFailed++
                Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $directory.FullName -Message $T.CleanAccessDenied
                continue
            }
            if ($dirAttrs -eq -1 -or ($dirAttrs -band $reparseFlag) -ne 0) { continue }
            if ($directory.FullName -ne $normalizedRoot -and -not (Test-CleanupPhysicalDirectory $directory -StopAtRoot $normalizedRoot -StopRootNormalized)) { continue }
            $dirsChecked++
            $canRemoveDirectory = $removeEmptyDirs -and $directory.FullName -ne $normalizedRoot
            try {
                foreach ($entry in $directory.EnumerateFileSystemInfos()) {
                    if ($heartbeat.ElapsedMilliseconds -ge $scanHeartbeatMs) { & $showScan }
                    try {
                        $entryAttrs = [int]$entry.Attributes
                        if ($entryAttrs -eq -1 -or ($entryAttrs -band $reparseFlag) -ne 0) {
                            $canRemoveDirectory = $false
                            continue
                        }
                        if ($entry -is [IO.DirectoryInfo]) {
                            if ($hasExclusions -and $effectiveExclusions -contains $entry.Name) { $canRemoveDirectory = $false }
                            else { $pending.Push($entry) }
                            continue
                        }
                        $filesChecked++
                        if ($useFastEligibility) {
                            if ($MinAgeMinutes -gt 0 -and $entry.LastWriteTimeUtc -ge $ageCutoffUtc) {
                                $filesPreserved++
                                $canRemoveDirectory = $false
                                continue
                            }
                            if ($hasIncludeFilter -and $effectivePatterns.Count -gt 0) {
                                $matched = $false
                                foreach ($pattern in $effectivePatterns) {
                                    if ($entry.Name -like $pattern) {
                                        $matched = $true
                                        break
                                    }
                                }
                                if (-not $matched) {
                                    $filesPreserved++
                                    $canRemoveDirectory = $false
                                    continue
                                }
                            }
                            if ($hasExclusions -and $effectiveExclusions -contains $entry.Name) {
                                $filesPreserved++
                                $canRemoveDirectory = $false
                                continue
                            }
                        } elseif (-not (Test-CleanupFileEligible -FileInfo $entry -Root $normalizedRoot -MinAgeMinutes $MinAgeMinutes -IncludePatterns $IncludePatterns -ExcludePathSegments $ExcludePathSegments)) {
                            $filesPreserved++
                            $canRemoveDirectory = $false
                            continue
                        }
                        $bytes = [int64]$entry.Length
                        try {
                            if (-not $cleanupDirectory.RemoveEntry($entry.FullName, $false, $ageCutoffUtc)) {
                                $filesPreserved++
                                $canRemoveDirectory = $false
                                continue
                            }
                            $filesDeleted++
                            Write-CleanupEvent -Level DELETE_OK -TargetId $TargetId -TargetLabel $Label -Path $entry.FullName -Bytes $bytes -Message 'Deleted file'
                        } catch {
                            $baseEx = $_.Exception.GetBaseException()
                            if ($baseEx -is [System.IO.FileNotFoundException] -or $baseEx -is [System.IO.DirectoryNotFoundException]) {
                                continue
                            }
                            $filesFailed++
                            $canRemoveDirectory = $false
                            $level = if (Test-CleanupLockedError $_) { 'SKIP_LOCKED' } else { 'ERROR' }
                            $errMsg = Format-CleanupErrorMessage -Message $_.Exception.Message -Path $entry.FullName
                            Write-CleanupEvent -Level $level -ItemEvent -TargetId $TargetId -TargetLabel $Label -Path $entry.FullName -Bytes $bytes -Message $errMsg
                        }
                    } catch {
                        $baseEx = $_.Exception.GetBaseException()
                        if ($baseEx -is [System.IO.FileNotFoundException] -or $baseEx -is [System.IO.DirectoryNotFoundException]) {
                            continue
                        }
                        $filesFailed++
                        $canRemoveDirectory = $false
                        $entryPath = if ($entry -and $entry.FullName) { $entry.FullName } else { $directory.FullName }
                        $level = if (Test-CleanupLockedError $_) { 'SKIP_LOCKED' } else { 'ERROR' }
                        $errMsg = Format-CleanupErrorMessage -Message $_.Exception.Message -Path $entryPath
                        Write-CleanupEvent -Level $level -ItemEvent -TargetId $TargetId -TargetLabel $Label -Path $entryPath -Message $errMsg
                    }
                }
                if ($canRemoveDirectory) { $emptyCandidates.Push($directory.FullName) }
            } catch [System.UnauthorizedAccessException] {
                $dirsFailed++
                Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $directory.FullName -Message $T.CleanAccessDenied
            } catch {
                $dirsFailed++
                Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $Label -Path $directory.FullName -Message $T.CleanScanError
            }
        }

        # Children were visited after their parents. Pop them first and let Windows
        # enforce emptiness at deletion time, including files created during the scan.
        while ($emptyCandidates.Count) {
            $dir = $emptyCandidates.Pop()
            if ($heartbeat.ElapsedMilliseconds -ge $scanHeartbeatMs) {
                $emptyLine = ($T.CleanEmptyDirs -f $Label, $emptyCandidates.Count, $dirsDeleted, [int]$timer.Elapsed.TotalSeconds)
                if ($isInteractive) {
                    Invoke-UiInteractiveScanTick -Text $emptyLine -Tick $scanTick
                    $scanTick++
                } else {
                    Write-Line $emptyLine Cyan
                }
                $heartbeat.Restart()
            }
            if (-not (Test-CleanupCandidatePath -Root $normalizedRoot -Candidate $dir)) { continue }
            try {
                if (-not $cleanupDirectory.RemoveEntry($dir, $true, [datetime]::MaxValue)) { continue }
                $dirsDeleted++
                Write-CleanupEvent -Level DELETE_DIR -TargetId $TargetId -TargetLabel $Label -Path $dir -Message 'Deleted empty directory'
            } catch {
                $baseEx = $_.Exception.GetBaseException()
                $win32 = $baseEx.HResult -band 0xffff
                if ($win32 -in @(2, 3, 145)) { continue } # FILE_NOT_FOUND, PATH_NOT_FOUND, ERROR_DIR_NOT_EMPTY
                $dirsFailed++
                $level = if (Test-CleanupLockedError $_) { 'SKIP_LOCKED' } else { 'ERROR' }
                $errMsg = Format-CleanupErrorMessage -Message $_.Exception.Message -Path $dir
                Write-CleanupEvent -Level $level -ItemEvent -TargetId $TargetId -TargetLabel $Label -Path $dir -Message $errMsg
            }
        }
    } finally {
        if ($isInteractive) { Clear-UiInteractiveLine }
        $cleanupDirectory.Dispose()
    }

    if ($UseFancyUi) {
        Write-Line ("  ✨ $($T.CleanSummary -f $Label)") Magenta
        Write-Line ("    🔎 $($T.CleanFilesChecked)   : {0}" -f $filesChecked) Cyan
        Write-Line ("    🔎 $($T.CleanDirsChecked)   : {0}" -f $dirsChecked) Cyan
        Write-Line ("    🛡️ $($T.CleanFilesPreserved) : {0}" -f $filesPreserved) DarkGray
        Write-Line ("    ✅ $($T.CleanFilesDel)   : {0}" -f $filesDeleted) Green
        Write-Line ("    ✅ $($T.CleanDirsDel)   : {0}" -f $dirsDeleted) Green
        Write-Line ("    ❌ $($T.CleanFilesLock)  : {0}" -f $filesFailed) Red
        Write-Line ("    ❌ $($T.CleanDirsLock)  : {0}" -f $dirsFailed) Red
    } else {
        Write-Line ("[SUMMARY] {0}" -f $Label) Magenta
        Write-Line ("  {0}: {1}" -f $T.CleanFilesChecked, $filesChecked) Cyan
        Write-Line ("  {0}: {1}" -f $T.CleanDirsChecked, $dirsChecked) Cyan
        Write-Line ("  {0}: {1}" -f $T.CleanFilesPreserved, $filesPreserved) DarkGray
        Write-Line ("  {0}: {1}" -f $T.CleanFilesDel, $filesDeleted) Green
        Write-Line ("  {0}: {1}" -f $T.CleanDirsDel, $dirsDeleted) Green
        Write-Line ("  {0}: {1}" -f $T.CleanFilesLock, $filesFailed) Red
        Write-Line ("  {0}: {1}" -f $T.CleanDirsLock, $dirsFailed) Red
        if ($isInteractive) {
            Write-Line ("  {0}: {1}" -f $T.UiCleanupElapsed, (Format-UiElapsed $timer.Elapsed.TotalSeconds)) DarkGray
        }
    }

    if ($null -ne $script:CleanupRunStats) {
        $script:CleanupRunStats.FilesChecked += $filesChecked
        $script:CleanupRunStats.DirsChecked += $dirsChecked
        $script:CleanupRunStats.FilesDeleted += $filesDeleted
        $script:CleanupRunStats.DirsDeleted += $dirsDeleted
        $script:CleanupRunStats.FilesPreserved += $filesPreserved
        $script:CleanupRunStats.FilesFailed += $filesFailed
        $script:CleanupRunStats.DirsFailed += $dirsFailed
    }

    Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $Label -Path $Path -Message ("FilesDeleted={0};DirsDeleted={1};SkippedOrFailedFiles={2};SkippedOrFailedDirs={3};FilesChecked={4};DirsChecked={5};ElapsedMs={6};PreservedFiles={7}" -f $filesDeleted, $dirsDeleted, $filesFailed, $dirsFailed, $filesChecked, $dirsChecked, $timer.ElapsedMilliseconds, $filesPreserved)
}

function Get-CliCleanupActionDefinitions {
    return @(
        [pscustomobject]@{ key = '1'; section = 'safe'; label = $T.CliCleanupAction1; description = $T.CliCleanupDescription1; targetIds = @('user-temp', 'windows-temp'); deep = $false; confirmation = 'none'; risk = $T.CliCleanupRiskLow; retention = $T.CliCleanupRetention24Hours }
        [pscustomobject]@{ key = '2'; section = 'safe'; label = $T.CliCleanupAction2; description = $T.CliCleanupDescription2; targetIds = @('directx-cache', 'nvidia-cache', 'steam-cache'); deep = $false; confirmation = 'none'; risk = $T.CliCleanupRiskMedium; retention = $T.CliCleanupRetentionPolicy }
        [pscustomobject]@{ key = '3'; section = 'safe'; label = $T.CliCleanupAction3; description = $T.CliCleanupDescription3; targetIds = @('thumbnails', 'inet-cache', 'delivery-optimization', 'windows-font-cache', 'windows-error-reports'); deep = $false; confirmation = 'none'; risk = $T.CliCleanupRiskLow; retention = $T.CliCleanupRetentionPolicy }
        [pscustomobject]@{ key = '4'; section = 'safe'; label = $T.CliCleanupAction4; description = $T.CliCleanupDescription4; targetIds = @('user-temp', 'windows-temp', 'directx-cache', 'nvidia-cache', 'steam-cache', 'thumbnails', 'inet-cache', 'delivery-optimization', 'windows-font-cache', 'windows-error-reports'); deep = $false; confirmation = 'none'; risk = $T.CliCleanupRiskMedium; retention = $T.CliCleanupRetentionPolicy }
        [pscustomobject]@{ key = '5'; section = 'confirmed'; label = $T.CliCleanupAction5; description = $T.CliCleanupDescription5; targetIds = @('crash-dumps'); deep = $false; confirmation = 'y'; risk = $T.CliCleanupRiskHigh; retention = $T.CliCleanupNoAgeRule }
        [pscustomobject]@{ key = '6'; section = 'confirmed'; label = $T.CliCleanupAction6; description = $T.CliCleanupDescription6; targetIds = @('recycle-bin'); deep = $false; confirmation = 'y'; risk = $T.CliCleanupRiskHigh; retention = $T.CliCleanupNoAgeRule }
        [pscustomobject]@{ key = '7'; section = 'advanced'; label = $T.CliCleanupAction7; description = $T.CliCleanupDescription7; targetIds = @('component-store'); deep = $true; confirmation = 'CONFIRM'; risk = $T.CliCleanupRiskMedium; retention = $T.CliCleanupNoAgeRule }
        [pscustomobject]@{ key = '8'; section = 'advanced'; label = $T.CliCleanupAction8; description = $T.CliCleanupDescription8; targetIds = @('windows-update-downloads'); deep = $true; confirmation = 'CONFIRM'; risk = $T.CliCleanupRiskHigh; retention = $T.CliCleanupNoAgeRule }
        [pscustomobject]@{ key = '9'; section = 'advanced'; label = $T.CliCleanupAction9; description = $T.CliCleanupDescription9; targetIds = @('windows-prefetch'); deep = $true; confirmation = 'CONFIRM'; risk = $T.CliCleanupRiskMedium; retention = $T.CliCleanupRetention30Days }
    )
}

function Write-CliCleanupActionDetails {
    param([pscustomobject]$Action)

    Write-UiHeader $Action.label 'Cleanup'
    Write-Line $Action.description Gray
    Write-Line ''
    Write-Line ("{0}:" -f $T.CliCleanupScope) Cyan

    $definitions = @(Get-CleanupTargetDefinitions)
    foreach ($targetId in @($Action.targetIds)) {
        $target = $definitions | Where-Object { $_.id -eq $targetId } | Select-Object -First 1
        if ($null -ne $target) {
            Write-Line ("  - {0}: {1}" -f $target.label, $target.path) Gray
        }
    }

    Write-Line ("{0}: {1}" -f $T.CliCleanupRisk, $Action.risk) Yellow
    Write-Line ("{0}: {1}" -f $T.CliCleanupRetention, $Action.retention) DarkGray
    Write-Line ''
}

function Invoke-CliCleanupSelection {
    param(
        [string]$Choice,
        [scriptblock]$ReadInput = { param([string]$Prompt) Read-UiInput $Prompt },
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        }
    )

    if ($Choice -eq '0') {
        return 'back'
    }

    $action = Get-CliCleanupActionDefinitions | Where-Object { $_.key -eq $Choice } | Select-Object -First 1
    if ($null -eq $action) {
        return 'invalid'
    }

    Write-CliCleanupActionDetails -Action $action
    $confirmed = $false
    switch ($action.confirmation) {
        'y' {
            $answer = [string](& $ReadInput $T.CliCleanupYesPrompt)
            if ($answer.ToLowerInvariant() -ne 'y') {
                Write-Status Warning $T.ActionSkipped
                return 'cancelled'
            }
            $confirmed = $true
        }
        'CONFIRM' {
            $answer = [string](& $ReadInput $T.CliCleanupAdvancedPrompt)
            if ($answer -cne 'CONFIRM') {
                Write-Status Warning $T.ActionSkipped
                return 'cancelled'
            }
            $confirmed = $true
        }
    }

    & $CleanupInvoker ([string[]]$action.targetIds) ([bool]$action.deep) $confirmed | Out-Null
    return 'completed'
}

function Show-CleanupCenter {
    param(
        [scriptblock]$InputReader = { param([string]$Prompt) Read-UiInput $Prompt },
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        },
        [scriptblock]$PauseAction = { Pause-Back }
    )

    while ($true) {
        Write-Header
        Write-UiHeader $T.CliCleanupTitle 'Cleanup'
        $actions = @(Get-CliCleanupActionDefinitions)

        Write-Section $T.CliCleanupSafe Green
        foreach ($action in @($actions | Where-Object { $_.section -eq 'safe' })) {
            Write-MenuItem $action.key $action.label Green 'Safe'
        }

        Write-Section $T.CliCleanupConfirmed Yellow
        foreach ($action in @($actions | Where-Object { $_.section -eq 'confirmed' })) {
            Write-MenuItem $action.key $action.label Yellow 'Confirm'
        }

        Write-Section $T.CliCleanupAdvanced Red
        foreach ($action in @($actions | Where-Object { $_.section -eq 'advanced' })) {
            Write-MenuItem $action.key $action.label Red 'Advanced'
        }
        Write-MenuItem '0' $T.CliCleanupBack Cyan 'Back'
        Write-Line ''

        $choice = [string](& $InputReader $T.PromptChoice)
        try {
            $result = Invoke-CliCleanupSelection -Choice $choice -ReadInput $InputReader -CleanupInvoker $CleanupInvoker
            if ($result -eq 'back') {
                return
            }
            if ($result -eq 'invalid') {
                Write-Status Error $T.InvalidChoice
            }
        } catch {
            Write-Status Error ("{0}: {1}" -f $T.CliCleanupFailed, $_.Exception.Message)
        }

        & $PauseAction
    }
}

function Clean-Temp {
    param(
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        }
    )

    & $CleanupInvoker ([string[]]@('user-temp', 'windows-temp')) $false $false | Out-Null
}

function Get-SteamInstallPaths {
    $paths = [System.Collections.Generic.List[string]]::new()

    $registryKeys = @(
        'HKCU:\Software\Valve\Steam',
        'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam',
        'HKLM:\SOFTWARE\Valve\Steam'
    )

    foreach ($key in $registryKeys) {
        try {
            $props = Get-ItemProperty -Path $key -ErrorAction Stop
            foreach ($name in @('SteamPath', 'InstallPath')) {
                if ($props.$name -and (Test-Path -LiteralPath $props.$name)) {
                    [void]$paths.Add((Resolve-Path -LiteralPath $props.$name).Path)
                }
            }
        } catch {
        }
    }

    $defaultPaths = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Steam'),
        (Join-Path $env:ProgramFiles 'Steam')
    )

    foreach ($path in $defaultPaths) {
        if ($path -and (Test-Path -LiteralPath $path)) {
            [void]$paths.Add((Resolve-Path -LiteralPath $path).Path)
        }
    }

    return @($paths.ToArray() | Sort-Object -Unique)
}

function Get-SteamLibraryPaths {
    $libraryPaths = [System.Collections.Generic.List[string]]::new()

    foreach ($steamPath in Get-SteamInstallPaths) {
        [void]$libraryPaths.Add($steamPath)

        $libraryFile = Join-Path $steamPath 'steamapps\libraryfolders.vdf'
        if (-not (Test-Path -LiteralPath $libraryFile)) {
            continue
        }

        try {
            $content = Get-Content -LiteralPath $libraryFile -Raw -ErrorAction Stop
            $vdfMatches = [regex]::Matches($content, '"path"\s+"([^"]+)"')
            foreach ($match in $vdfMatches) {
                $path = $match.Groups[1].Value -replace '\\\\', '\'
                if (Test-Path -LiteralPath $path) {
                    [void]$libraryPaths.Add((Resolve-Path -LiteralPath $path).Path)
                }
            }
        } catch {
            Write-Status Warning ("Failed to read Steam library folders file: " + $libraryFile)
        }
    }

    return @($libraryPaths.ToArray() | Sort-Object -Unique)
}

function Clean-SteamShaderCache {
    param(
        [string]$AppId = '730',
        [string]$Label = 'Steam shader cache'
    )

    $libraryPaths = @(Get-SteamLibraryPaths)
    if ($libraryPaths.Count -eq 0) {
        Write-Line ''
        Write-Status Warning "No Steam installation / libraries found."
        return
    }

    $targets = [System.Collections.Generic.List[string]]::new()
    foreach ($libraryPath in $libraryPaths) {
        $target = Join-Path $libraryPath ("steamapps\shadercache\{0}" -f $AppId)
        if (Test-Path -LiteralPath $target) {
            [void]$targets.Add((Resolve-Path -LiteralPath $target).Path)
        }
    }

    $uniqueTargets = @($targets.ToArray() | Sort-Object -Unique)
    if ($uniqueTargets.Count -eq 0) {
        Write-Line ''
        Write-Status Warning ("Shader cache folder not found for app ID: " + $AppId)
        return
    }

    foreach ($target in $uniqueTargets) {
        Remove-FolderContents -Path $target -Label ("{0} app {1}: {2}" -f $Label, $AppId, $target) -TargetId 'steam-cache'
    }
}

function Clean-Game {
    param(
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        }
    )

    & $CleanupInvoker ([string[]]@('directx-cache', 'nvidia-cache', 'steam-cache')) $false $false | Out-Null
}

function Invoke-WithTemporarilyStoppedServices {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$ServiceNames,
        [Parameter(Mandatory = $true)]
        [scriptblock]$Action,
        [scriptblock]$GetServiceState = {
            param([string]$Name)
            Get-Service -Name $Name -ErrorAction Stop
        },
        [scriptblock]$StopService = {
            param([string]$Name)
            Stop-Service -Name $Name -ErrorAction Stop
            (Get-Service -Name $Name -ErrorAction Stop).WaitForStatus(
                [ServiceProcess.ServiceControllerStatus]::Stopped,
                [TimeSpan]::FromSeconds(30)
            )
        },
        [scriptblock]$StartService = {
            param([string]$Name)
            Start-Service -Name $Name -ErrorAction Stop
            (Get-Service -Name $Name -ErrorAction Stop).WaitForStatus(
                [ServiceProcess.ServiceControllerStatus]::Running,
                [TimeSpan]::FromSeconds(30)
            )
        }
    )

    $uniqueNames = [Collections.Generic.List[string]]::new()
    foreach ($serviceName in @($ServiceNames)) {
        if ([string]::IsNullOrWhiteSpace($serviceName) -or $uniqueNames -contains $serviceName) {
            continue
        }
        $uniqueNames.Add($serviceName) | Out-Null
    }
    if ($uniqueNames.Count -eq 0) {
        throw 'At least one Windows service name is required.'
    }

    $servicesToRestore = [Collections.Generic.List[string]]::new()
    $originalStates = @{}
    $operationError = $null
    $restoreErrors = [Collections.Generic.List[string]]::new()

    try {
        # Snapshot every service before changing any of them. Stopping one service can affect another.
        foreach ($serviceName in $uniqueNames) {
            $serviceState = & $GetServiceState $serviceName
            if ($null -eq $serviceState) {
                throw ("Windows service state was not returned: {0}" -f $serviceName)
            }

            $status = [string]$serviceState.Status
            if ($status -notin @('Running', 'Stopped')) {
                throw ("Windows service is not in a stable Running/Stopped state: {0} ({1})" -f $serviceName, $status)
            }
            $originalStates[$serviceName] = $status
        }

        $stopAct = Start-UiActivity -Label $T.UiStoppingServices -QuietWhenRedirected
        try {
            foreach ($serviceName in $uniqueNames) {
                if ($originalStates[$serviceName] -eq 'Running') {
                    Update-UiActivity -Handle $stopAct -Label ("{0} ({1})" -f $T.UiStoppingServices, $serviceName)
                    $servicesToRestore.Add($serviceName) | Out-Null
                    & $StopService $serviceName

                    $stoppedState = & $GetServiceState $serviceName
                    if ($null -eq $stoppedState -or [string]$stoppedState.Status -ne 'Stopped') {
                        throw ("Windows service did not reach Stopped: {0}" -f $serviceName)
                    }
                }
            }
        } finally {
            Complete-UiActivity -Handle $stopAct -Status Clear
        }

        & $Action
    } catch {
        $operationError = $_
    } finally {
        $restoreAct = if ($servicesToRestore.Count -gt 0) { Start-UiActivity -Label $T.UiRestoringServices -QuietWhenRedirected } else { $null }
        try {
            for ($index = $servicesToRestore.Count - 1; $index -ge 0; $index--) {
                $serviceName = $servicesToRestore[$index]
                Update-UiActivity -Handle $restoreAct -Label ("{0} ({1})" -f $T.UiRestoringServices, $serviceName)
                try {
                    $currentState = & $GetServiceState $serviceName
                    if ($null -eq $currentState -or [string]$currentState.Status -ne 'Running') {
                        & $StartService $serviceName
                        $restoredState = & $GetServiceState $serviceName
                        if ($null -eq $restoredState -or [string]$restoredState.Status -ne 'Running') {
                            throw ("Windows service did not return to Running: {0}" -f $serviceName)
                        }
                    }
                } catch {
                    $restoreErrors.Add(("{0}: {1}" -f $serviceName, $_.Exception.Message)) | Out-Null
                }
            }
        } finally {
            Complete-UiActivity -Handle $restoreAct -Status Clear
        }
    }

    if ($null -ne $operationError) {
        if ($restoreErrors.Count -gt 0) {
            $operationError.Exception.Data['ServiceRestoreErrors'] = ($restoreErrors -join '; ')
        }
        throw $operationError
    }
    if ($restoreErrors.Count -gt 0) {
        throw ("Failed to restore Windows service state: {0}" -f ($restoreErrors -join '; '))
    }
}

function Invoke-WindowsUpdateDownloadCleanup {
    param(
        [string]$TargetId = 'windows-update-downloads',
        [string]$TargetLabel = 'Windows Update downloads'
    )

    Ensure-Admin
    if ([string]::IsNullOrWhiteSpace($env:SystemRoot)) {
        throw 'The Windows SystemRoot environment variable is unavailable.'
    }

    $updateDownloadPath = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
    Write-CleanupEvent -Level INFO -TargetId $TargetId -TargetLabel $TargetLabel -Path $updateDownloadPath -Message 'Temporarily stopping running Windows Update services before cleanup'

    $cleanupAction = {
        Remove-FolderContents -Path $updateDownloadPath -Label $TargetLabel -TargetId $TargetId
    }.GetNewClosure()

    try {
        Invoke-WithTemporarilyStoppedServices -ServiceNames @('wuauserv', 'BITS') -Action $cleanupAction
    } catch {
        Write-CleanupEvent -Level ERROR -TargetId $TargetId -TargetLabel $TargetLabel -Path $updateDownloadPath -Message $_.Exception.Message
        throw
    }

    Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $TargetLabel -Path $updateDownloadPath -Message 'Windows Update download cleanup completed and original service states were restored'
}

function Invoke-DeliveryOptimizationCleanup {
    param(
        [string]$TargetId = 'delivery-optimization',
        [string]$TargetLabel = 'Delivery Optimization cache'
    )

    Ensure-Admin
    Write-CleanupEvent -Level INFO -TargetId $TargetId -TargetLabel $TargetLabel -Path 'Delivery Optimization cache' -Message 'Starting supported Delivery Optimization cache cleanup'

    $command = Get-Command -Name Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue
    if (-not $command) {
        $message = 'Delete-DeliveryOptimizationCache is not available on this Windows installation.'
        Write-Status Warning $message
        Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $TargetLabel -Path 'Delivery Optimization cache' -Message $message
        return
    }

    $act = Start-UiActivity -Label $T.UiCleaningDO -QuietWhenRedirected
    try {
        Delete-DeliveryOptimizationCache -Force -ErrorAction Stop
        Complete-UiActivity -Handle $act -Status Clear
        Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $TargetLabel -Path 'Delivery Optimization cache' -Message 'Delivery Optimization cache cleanup completed; pinned files were preserved'
    } catch {
        Complete-UiActivity -Handle $act -Status Clear
        $message = $_.Exception.Message
        Write-Status Warning $message
        Write-CleanupEvent -Level WARN -TargetId $TargetId -TargetLabel $TargetLabel -Path 'Delivery Optimization cache' -Message $message
    }
}

function Invoke-ComponentStoreCleanup {
    param(
        [string]$TargetId = 'component-store',
        [string]$TargetLabel = 'Windows Component Store'
    )

    Ensure-Admin
    $dismPath = Join-Path $env:SystemRoot 'System32\dism.exe'
    if (-not (Test-Path -LiteralPath $dismPath -PathType Leaf)) {
        throw 'DISM was not found in the Windows System32 directory.'
    }

    Write-CleanupEvent -Level INFO -TargetId $TargetId -TargetLabel $TargetLabel -Path 'DISM /StartComponentCleanup' -Message 'Starting supported Windows Component Store cleanup'
    $act = Start-UiActivity -Label $T.UiRunningDism -QuietWhenRedirected
    try {
        & $dismPath /Online /Cleanup-Image /StartComponentCleanup | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw ("DISM Component Store cleanup failed with exit code {0}." -f $LASTEXITCODE)
        }
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }
    if (Test-NetBoostInteractiveConsole) {
        Write-Status Ok ("$TargetLabel ({0})" -f (Format-UiElapsed $act.Stopwatch.Elapsed.TotalSeconds))
    }

    Write-CleanupEvent -Level SUMMARY -TargetId $TargetId -TargetLabel $TargetLabel -Path 'DISM /StartComponentCleanup' -Message 'Windows Component Store cleanup completed without ResetBase'
}

function Clean-System {
    param(
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        }
    )

    & $CleanupInvoker ([string[]]@('thumbnails', 'inet-cache', 'delivery-optimization', 'windows-font-cache', 'windows-error-reports')) $false $false | Out-Null
}

function Clean-RecycleBin {
    param(
        [scriptblock]$ReadInput = { param([string]$Prompt) Read-UiInput $Prompt },
        [scriptblock]$CleanupInvoker = {
            param([string[]]$TargetIds, [bool]$Deep, [bool]$Confirmed)
            Invoke-CleanupTargetSet -TargetIds $TargetIds -Deep $Deep -Confirmed $Confirmed
        }
    )

    return Invoke-CliCleanupSelection -Choice '6' -ReadInput $ReadInput -CleanupInvoker $CleanupInvoker
}

function Get-TaskStatusText {
    try {
        $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction Stop
        return $task.State.ToString()
    } catch {
        return 'Not installed'
    }
}

function Write-DashboardLine {
    param(
        [string]$Text = '',
        [ConsoleColor]$Color = [ConsoleColor]::DarkCyan
    )

    $width = 66
    if ($Text.Length -gt $width) {
        $Text = $Text.Substring(0, $width - 3) + '...'
    }

    Write-Line ('| {0,-66} |' -f $Text) $Color
}

function Show-Dashboard {
    $act = Start-UiActivity -Label $T.UiLoadingDash -QuietWhenRedirected
    try {
        $adapterText = 'No online adapter'
        $dnsText = 'Unknown'
        $adapter = Get-GameAdapter

        if ($adapter) {
            $adapterText = ('{0} ({1})' -f $adapter.Name, $adapter.Status)
            $dnsText = Get-CurrentDnsText -InterfaceIndex $adapter.InterfaceIndex
        }
        $taskStatusText = Get-TaskStatusText
    } finally {
        Complete-UiActivity -Handle $act -Status Clear
    }

    Write-UiHeader $T.DashHead 'Runtime'

    Write-CardLine 'Header' $T.CardTime (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') DarkGray
    Write-CardLine 'Adapter' $T.CardAdapter $adapterText Gray

    $dnsVal = $dnsText
    if ($dnsVal -match 'DHCP') { $dnsVal = $T.DnsStatusAuto }
    Write-CardLine 'Dns' $T.CardDns $dnsVal Green

    Write-CardLine 'Task' $T.CardTask $taskStatusText Yellow
    $runtimeText = 'PowerShell {0} | Windows {1}' -f $PSVersionTable.PSVersion, [Environment]::OSVersion.Version
    Write-CardLine 'Runtime' $T.CardRuntime $runtimeText Magenta

    if ($UseFancyUi) {
        Write-Line '════════════════════════════════════════════════════════════════════' Cyan
    } elseif (Test-NetBoostUnicodeConsole) {
        Write-UiDivider -Width 70 -Color Cyan
    } else {
        Write-Line '+--------------------------------------------------------------------+' Cyan
    }
}

function Show-Help {
    Write-Line ''
    Write-Line ("{0} v{1}" -f $AppName, $AppVersion) White
    Write-Line ''
    Write-Line 'Usage:' Cyan
    Write-Line '  NetBoost_Command_Center.bat' Green
    Write-Line '  NetBoost_Command_Center.bat --auto-dns' Green
    Write-Line '  NetBoost_Command_Center.bat --google' Green
    Write-Line '  NetBoost_Command_Center.bat --cloudflare' Green
    Write-Line '  NetBoost_Command_Center.bat --reset-dns' Green
    Write-Line '  NetBoost_Command_Center.bat --status' Green
    Write-Line '  NetBoost_Command_Center.bat --dashboard' Green
    Write-Line '  NetBoost_Command_Center.bat --mole' Green
    Write-Line '  NetBoost_Command_Center.bat --win11debloat' Green
    Write-Line '  NetBoost_Command_Center.bat --detailed-cleanup-logs' Green
    Write-Line '  NetBoost_Command_Center.bat --lang en' Green
    Write-Line '  NetBoost_Command_Center.bat --lang vi' Green
    Write-Line '  NetBoost_Command_Center.bat --check-throttle' Green
    Write-Line '  NetBoost_Command_Center.bat --optimize-throttle' Green
    Write-Line '  NetBoost_Command_Center.bat --revert-throttle' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-status | --cs2-plan' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-optimize | --cs2-restore' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-priority' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-priority-plan' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-priority-restore' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-plan --cs2-exe "D:\SteamLibrary\steamapps\common\Counter-Strike Global Offensive\game\bin\win64\cs2.exe"' Green
    Write-Line '  NetBoost_Command_Center.bat --cs2-audit-profile "C:\Profiles\CS2.nip"' Green
    Write-Line ''
}

function Switch-UiLanguage {
    $script:Language = if ($Language -eq 'EN') { 'VI' } else { 'EN' }
    Initialize-UiText
    Write-Status Ok $T.UiLanguageSwitched
    if (Test-NetBoostInteractiveConsole) {
        Start-Sleep -Milliseconds 350
    }
}

function Show-Menu {
    param(
        [scriptblock]$InputReader = { param([string]$Prompt) Read-UiInput $Prompt },
        [scriptblock]$CleanupCenter = { Show-CleanupCenter },
        [scriptblock]$MoleCenter = { Show-NetBoostMoleCenter },
        [scriptblock]$DebloatCenter = { Show-NetBoostDebloatCenter },
        [scriptblock]$ThrottleCenter = { Show-NetworkThrottleCenter },
        [scriptblock]$CS2Center = { Show-NetBoostCS2Center }
    )

    Ensure-Admin
    try { [Console]::Title = $AppName } catch {}

    while ($true) {
        Set-NetBoostWindowTitle
        Write-Header

        Write-Section 'Network / DNS' Cyan
        Write-MenuItem '1' $T.Menu1 Green 'AutoDns'
        Write-MenuItem '2' $T.Menu2 Green 'Dns'
        Write-MenuItem '3' $T.Menu3 Green 'Dns'
        Write-MenuItem '4' $T.Menu4 Green 'Scan'
        Write-MenuItem '5' $T.Menu5 Green 'Task'
        Write-MenuItem '6' $T.Menu6 Green 'Reset'
        Write-MenuItem '7' $T.Menu7 Green 'Cleanup'
        Write-MenuItem '8' $T.Menu8 Green 'Reset'

        Write-Section 'Cleanup' Magenta
        Write-MenuItem '9' $T.Menu9 Yellow 'AllCache'
        Write-MenuItem '10' $T.Menu10 Yellow 'TempCache'
        Write-MenuItem '11' $T.Menu11 Yellow 'GameCache'
        Write-MenuItem '12' $T.Menu12 Yellow 'SysCache'
        Write-MenuItem '13' $T.Menu13 Yellow 'RecycleBin'

        Write-Section 'Tools' Blue
        Write-MenuItem '14' $T.Menu14 Cyan 'WinUtil'
        Write-MenuItem '15' $T.Menu15 Cyan 'Dashboard'
        Write-MenuItem '16' $T.Menu16 Cyan 'Tools'
        Write-MenuItem '18' $T.Menu18 Cyan 'Tools'
        Write-MenuItem '19' $T.Menu19 Cyan 'Tools'
        Write-MenuItem '20' $T.Menu20 Cyan 'Tools'
        Write-MenuItem '21' $T.Menu21 Cyan 'Tools'
        Write-MenuItem '0' $T.Menu0 Red 'Exit'
        Write-Line ''

        $choice = [string](& $InputReader $T.PromptChoice)
        $menuTitles = @{
            '1' = $T.Menu1; '2' = $T.Menu2; '3' = $T.Menu3; '4' = $T.Menu4
            '5' = $T.Menu5; '6' = $T.Menu6; '7' = $T.Menu7; '8' = $T.Menu8
            '9' = $T.Menu9; '10' = $T.Menu10; '11' = $T.Menu11; '12' = $T.Menu12
            '13' = $T.Menu13; '14' = $T.Menu14; '15' = $T.Menu15; '16' = $T.Menu16
            '18' = $T.Menu18; '19' = $T.Menu19; '20' = $T.Menu20; '21' = $T.Menu21
        }
        if ($menuTitles.ContainsKey($choice)) {
            Set-NetBoostWindowTitle $menuTitles[$choice]
        }

        try {
            switch ($choice) {
                '1' { Invoke-AutoDns; Pause-Back }
                '2' { Set-DnsProvider -ProviderName Google; Pause-Back }
                '3' { Set-DnsProvider -ProviderName Cloudflare; Pause-Back }
                '4' { Show-DnsStatus; Pause-Back }
                '5' { Install-AutoDnsTask; Pause-Back }
                '6' { Remove-AutoDnsTask; Pause-Back }
                '7' { Flush-Dns; Pause-Back }
                '8' { Reset-DnsToAuto; Pause-Back }
                '9' { & $CleanupCenter }
                '10' { Clean-Temp; Pause-Back }
                '11' { Clean-Game; Pause-Back }
                '12' { Clean-System; Pause-Back }
                '13' { Clean-RecycleBin; Pause-Back }
                '14' { Open-ChrisTitus; Pause-Back }
                '15' { Show-Dashboard; Pause-Back }
                '16' { Switch-UiLanguage }
                '18' { & $MoleCenter }
                '19' { & $DebloatCenter }
                '20' { & $ThrottleCenter }
                '21' { & $CS2Center }
                '0' { Set-NetBoostWindowTitle; return }
                default { Write-Status Error $T.InvalidChoice; Start-Sleep -Milliseconds 700 }
            }
        } catch {
            Write-Line ''
            Write-Status Error ("$($T.ActionFailed): {0}" -f $_.Exception.Message)
            Pause-Back
        } finally {
            Set-NetBoostWindowTitle
        }
    }
}

function Parse-Args {
    $mode = 'Menu'
    $invalidArguments = @()
    $detailedCleanupLogs = $false
    $cs2Exe = $null
    $nipPath = $null
    $actionCount = 0
    $langCount = 0
    $cs2ExeSeen = $false

    for ($i = 0; $i -lt $RawArgs.Count; $i++) {
        $raw = if ($null -eq $RawArgs[$i]) { '' } else { [string]$RawArgs[$i] }
        $arg = $raw.ToLowerInvariant()
        if ($arg -notin @('--lang', '-lang', '--detailed-cleanup-logs', '--cs2-exe')) { $actionCount++ }
        switch ($arg) {
            { $_ -in @('--lang', '-lang') } {
                $langCount++
                if ($langCount -gt 1) {
                    $invalidArguments += $arg
                    if ($i + 1 -lt $RawArgs.Count) {
                        $nextVal = [string]$RawArgs[$i + 1]
                        if ([string]::IsNullOrWhiteSpace($nextVal) -or (-not $nextVal.StartsWith('-') -and $nextVal -ne '/?')) { $i++ }
                    }
                } elseif ($i + 1 -lt $RawArgs.Count -and [string]$RawArgs[$i + 1] -in @('vi', 'en')) {
                    $i++
                } else {
                    $invalidArguments += "$arg (vi | en)"
                    if ($i + 1 -lt $RawArgs.Count) {
                        $nextVal = [string]$RawArgs[$i + 1]
                        if ([string]::IsNullOrWhiteSpace($nextVal) -or (-not $nextVal.StartsWith('-') -and $nextVal -ne '/?')) { $i++ }
                    }
                }
            }
            '--detailed-cleanup-logs' { $detailedCleanupLogs = $true }
            '--auto-dns' { $mode = 'AutoDns' }
            '-autodns' { $mode = 'AutoDns' }
            '-auto-dns' { $mode = 'AutoDns' }
            '--google' { $mode = 'Google' }
            '-google' { $mode = 'Google' }
            '--cloudflare' { $mode = 'Cloudflare' }
            '-cloudflare' { $mode = 'Cloudflare' }
            '--reset-dns' { $mode = 'ResetDns' }
            '-resetdns' { $mode = 'ResetDns' }
            '-reset-dns' { $mode = 'ResetDns' }
            '--status' { $mode = 'Status' }
            '-status' { $mode = 'Status' }
            '--dashboard' { $mode = 'Dashboard' }
            '-dashboard' { $mode = 'Dashboard' }
            '--mole' { $mode = 'Mole' }
            '--win11debloat' { $mode = 'Win11Debloat' }
            '--cs2' { $mode = 'CS2' }
            '--cs2-status' { $mode = 'CS2Status' }
            '--cs2-plan' { $mode = 'CS2Plan' }
            '--cs2-optimize' { $mode = 'CS2Optimize' }
            '--cs2-restore' { $mode = 'CS2Restore' }
            '--cs2-priority' { $mode = 'CS2Priority' }
            '--cs2-priority-plan' { $mode = 'CS2PriorityPlan' }
            '--cs2-priority-restore' { $mode = 'CS2PriorityRestore' }
            { $_ -in @('--cs2-exe', '--cs2-audit-profile') } {
                if ($arg -eq '--cs2-audit-profile') { $mode = 'CS2Audit' }
                if ($arg -eq '--cs2-exe') {
                    if ($cs2ExeSeen) { $invalidArguments += $arg }
                    $cs2ExeSeen = $true
                }
                $hasNext = ($i + 1 -lt $RawArgs.Count)
                $value = if ($hasNext) { [string]$RawArgs[$i + 1] } else { $null }
                if ([string]::IsNullOrWhiteSpace($value) -or $value.StartsWith('-') -or $value -eq '/?') {
                    $invalidArguments += $arg
                    if ($hasNext -and [string]::IsNullOrWhiteSpace($value)) { $i++ }
                } else {
                    $i++
                    if ($arg -eq '--cs2-exe') { $cs2Exe = $value } else { $nipPath = $value }
                }
            }
            '--check-throttle' { $mode = 'CheckThrottle' }
            '-check-throttle' { $mode = 'CheckThrottle' }
            '--optimize-throttle' { $mode = 'OptimizeThrottle' }
            '-optimize-throttle' { $mode = 'OptimizeThrottle' }
            '--revert-throttle' { $mode = 'RevertThrottle' }
            '-revert-throttle' { $mode = 'RevertThrottle' }
            '--help' { $mode = 'Help' }
            '-help' { $mode = 'Help' }
            '/?' { $mode = 'Help' }
            default { $invalidArguments += if ([string]::IsNullOrEmpty($raw)) { '""' } else { $raw } }
        }
    }

    if ($actionCount -gt 1) { $invalidArguments += $T.CliOneAction }
    if ($cs2Exe -and $mode -notin @('CS2','CS2Status','CS2Plan','CS2Optimize','CS2Priority','CS2PriorityPlan')) {
        $invalidArguments += '--cs2-exe'
    }
    return [pscustomobject]@{
        Mode = if ($invalidArguments.Count) { 'Invalid' } else { $mode }
        InvalidArguments = $invalidArguments
        DetailedCleanupLogs = $detailedCleanupLogs
        CS2Exe = $cs2Exe
        NipPath = $nipPath
    }
}

. (Join-Path $PSScriptRoot 'NetBoost.Cleanup.ps1')
. (Join-Path $PSScriptRoot 'NetBoost.Mole.ps1')
. (Join-Path $PSScriptRoot 'NetBoost.Win11Debloat.ps1')
. (Join-Path $PSScriptRoot 'NetBoost.NetworkThrottle.ps1')
. (Join-Path $PSScriptRoot 'NetBoost.CS2.ps1')

$parsed = Parse-Args
$script:DetailedCleanupLogs = $parsed.DetailedCleanupLogs

switch ($parsed.Mode) {
    'Help' { Show-Help }
    'Status' { Show-DnsStatus }
    'Dashboard' { Show-Dashboard }
    'Mole' { Show-NetBoostMoleCenter }
    'Win11Debloat' { Show-NetBoostDebloatCenter }
    'CS2' { Ensure-Admin;Show-NetBoostCS2Center -ExePath $parsed.CS2Exe }
    { $_ -in @('CS2Status','CS2Plan','CS2Audit','CS2Optimize','CS2Restore','CS2Priority','CS2PriorityPlan','CS2PriorityRestore') } {
        try {
            $result=switch($parsed.Mode){
                'CS2Status' { Get-NetBoostCS2Status -ExePath $parsed.CS2Exe }
                'CS2Plan' { Get-NetBoostCS2Plan -ExePath $parsed.CS2Exe }
                'CS2Audit' { Get-NetBoostNipAudit -Path $parsed.NipPath }
                'CS2Optimize' { Ensure-Admin;Invoke-NetBoostCS2Optimize -ExePath $parsed.CS2Exe }
                'CS2Restore' { Ensure-Admin;Restore-NetBoostCS2All }
                'CS2Priority' { Ensure-Admin;Set-NetBoostCS2ProcessPriority -ExePath $parsed.CS2Exe -IncludeDiscord }
                'CS2PriorityPlan' { Get-NetBoostCS2PriorityPlan -ExePath $parsed.CS2Exe -IncludeDiscord }
                'CS2PriorityRestore' { Ensure-Admin;Restore-NetBoostCS2Priority }
            }
            $result|ConvertTo-Json -Depth 12
            if($result.PSObject.Properties.Name -contains 'Success' -and -not $result.Success){exit 1}
        } catch {Write-Status Error $_.Exception.Message;exit 1}
    }
    'CheckThrottle' {
        $act = Start-UiActivity -Label $T.UiCheckingThrottle -QuietWhenRedirected
        try {
            $status = Get-NetworkThrottleStatus
        } finally {
            Complete-UiActivity -Handle $act -Status Clear
        }
        $ui = Get-NetBoostNetworkThrottleText
        Write-UiHeader $ui.Header 'Tools'
        foreach ($item in $status.Items) {
            Write-Host ("  {0,-14} {1,-35} -> {2}" -f $item.Status, $item.Id, $item.DisplayVal)
        }
    }
    'OptimizeThrottle' {
        $act = Start-UiActivity -Label $T.UiOptimizingThrottle -QuietWhenRedirected
        try {
            $res = Optimize-NetworkThrottle
        } finally {
            Complete-UiActivity -Handle $act -Status Clear
        }
        $ui = Get-NetBoostNetworkThrottleText
        if ($res.Success) {
            Write-Status Ok ($ui.OptSuccess -f $res.BackupPath)
        } else {
            Write-Status Error ($ui.OptFailed -f ($res.Errors -join '; '))
            exit 1
        }
    }
    'RevertThrottle' {
        $act = Start-UiActivity -Label $T.UiRevertingThrottle -QuietWhenRedirected
        try {
            $res = Restore-NetworkThrottle
        } finally {
            Complete-UiActivity -Handle $act -Status Clear
        }
        $ui = Get-NetBoostNetworkThrottleText
        if ($res.Success) {
            $message = if ($res.AlreadyRestored) { $ui.AlreadyRestored } else { $ui.RestoreSuccess -f $res.BackupPath }
            Write-Status Ok $message
        } else {
            Write-Status Error ($ui.RestoreFailed -f ($res.Errors -join '; '))
            exit 1
        }
    }
    'AutoDns' {
        try {
            Invoke-AutoDns
            if (-not $script:LastDnsActionSucceeded) { exit 1 }
        } catch {
            Write-Status Error $_.Exception.Message
            exit 1
        }
    }
    'Google' {
        try {
            Set-DnsProvider -ProviderName Google
            if (-not $script:LastDnsActionSucceeded) { exit 1 }
        } catch {
            Write-Status Error $_.Exception.Message
            exit 1
        }
    }
    'Cloudflare' {
        try {
            Set-DnsProvider -ProviderName Cloudflare
            if (-not $script:LastDnsActionSucceeded) { exit 1 }
        } catch {
            Write-Status Error $_.Exception.Message
            exit 1
        }
    }
    'ResetDns' {
        try {
            Reset-DnsToAuto
            if (-not $script:LastDnsActionSucceeded) { exit 1 }
        } catch {
            Write-Status Error $_.Exception.Message
            exit 1
        }
    }
    'Invalid' {
        Write-Status Error ($T.InvalidArgument -f ($parsed.InvalidArguments -join ', '))
        Show-Help
        exit 2
    }
    default { Show-Menu }
}
