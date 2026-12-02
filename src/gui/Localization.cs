using System;
using System.Collections.Generic;

namespace NetBoostGui
{
    public enum UiLanguage
    {
        VI,
        EN
    }

    public sealed class UiStrings
    {
        public string AppTitle;
        public string AppSubtitle;
        public string NavDashboard;
        public string NavNetwork;
        public string NavCleanup;
        public string NavThrottle;
        public string NavCs2;
        public string NavTools;

        public string ModeLightLabel;
        public string ModeDarkLabel;
        public string OpenTerminalBtn;
        public string ConsoleToggleBtn;
        public string ConsoleHideBtn;
        public string ConsoleTitle;
        public string ConsoleClear;
        public string AdminBadge;
        public string StandardBadge;
        public string ElevateBtn;
        public string ReadyStatus;
        public string BusyStatus;
        public string CancelBtn;

        public string DashHeroTitle;
        public string DashHeroSub;
        public string DashRefresh;
        public string DashAdapter;
        public string DashDns;
        public string DashTask;
        public string DashRuntime;
        public string DashQuickTitle;
        public string QuickAutoDnsTitle;
        public string QuickAutoDnsSub;
        public string QuickCleanTitle;
        public string QuickCleanSub;
        public string QuickThrottleTitle;
        public string QuickThrottleSub;
        public string QuickCs2Title;
        public string QuickCs2Sub;

        public string NetTitle;
        public string NetSub;
        public string NetAutoBtn;
        public string NetGoogleBtn;
        public string NetCloudflareBtn;
        public string NetResetBtn;
        public string NetFlushBtn;
        public string NetTaskCreateBtn;
        public string NetTaskRemoveBtn;
        public string NetProbeCardTitle;
        public string NetTaskCardTitle;
        public string NetGoogleLabel;
        public string NetCloudflareLabel;
        public string NetAwaitingProbe;

        public string CleanTitle;
        public string CleanSub;
        public string CleanDetailedToggle;
        public string CleanSafeHeader;
        public string CleanConfirmHeader;
        public string CleanAdvancedHeader;
        public string CleanRunBtn;
        public string CleanLastRunTitle;
        public string CleanMetricsFmt;

        public string ThrTitle;
        public string ThrSub;
        public string ThrHealthLabel;
        public string ThrOptimizeBtn;
        public string ThrRestoreBtn;
        public string ThrRescanBtn;
        public string ThrBackupPresent;
        public string ThrBackupRestored;
        public string ThrBackupMissing;
        public string ThrCurrentLabel;
        public string ThrOptimalLabel;

        public string Cs2Title;
        public string Cs2Sub;
        public string Cs2ExeLabel;
        public string Cs2BrowseExe;
        public string Cs2DetectRefresh;
        public string Cs2PlanBtn;
        public string Cs2OptimizeBtn;
        public string Cs2PriorityPlanBtn;
        public string Cs2PriorityApplyBtn;
        public string Cs2PriorityRestoreBtn;
        public string Cs2RestoreAllBtn;
        public string Cs2AuditTitle;
        public string Cs2BrowseNip;
        public string Cs2TipsTitle;
        public string Cs2ApprovedBadge;
        public string Cs2ExcludedBadge;

        public string ToolsTitle;
        public string ToolsSub;
        public string WinUtilTitle;
        public string WinUtilDesc;
        public string WinUtilLaunch;
        public string MoleTitle;
        public string MoleDesc;
        public string DebloatTitle;
        public string DebloatDesc;
        public string ToolOpen;
        public string ToolPreview;
        public string ToolAnalyze;
        public string ToolCheckUpdate;
        public string ToolInstall;
        public string ToolUpdate;
        public string ToolRemove;
        public string ToolOpenCliManager;
        public string ToolInstalledBadge;
        public string ToolMissingBadge;
        public string ToolStatusUpToDateFmt;
        public string ToolStatusUpdateAvailFmt;
        public string ToolStatusNotInstalledFmt;
        public string ToolStatusUnknownVerFmt;
        public string ToolStatusCheckFailedFmt;
        public string ToolUpdateNowFmt;

        public string ModalConfirm;
        public string ModalCancel;
        public string ModalTypePromptFmt;
        public string ModalYesPrompt;
        public string ModalAdminTitle;
        public string ModalAdminBody;
        public string ModalAdminConfirm;

        public string BadgeOptimal;
        public string BadgeWarning;
        public string BadgeThrottled;
        public string BadgeInfo;

        public static UiStrings Get(UiLanguage lang)
        {
            if (lang == UiLanguage.EN)
            {
                return new UiStrings
                {
                    AppTitle = "NetBoost Command Center",
                    AppSubtitle = "Sakura Clay Edition • Network, Cleanup & CS2",
                    NavDashboard = "Overview",
                    NavNetwork = "Network & DNS",
                    NavCleanup = "Cleanup Center",
                    NavThrottle = "Network Throttle",
                    NavCs2 = "CS2 Preparation",
                    NavTools = "Optional Tools",

                    ModeLightLabel = "Sakura Light",
                    ModeDarkLabel = "Sakura Dark",
                    OpenTerminalBtn = "Terminal",
                    ConsoleToggleBtn = "Activity Log",
                    ConsoleHideBtn = "Hide Log",
                    ConsoleTitle = "Live Engine Stream",
                    ConsoleClear = "Clear",
                    AdminBadge = "Admin",
                    StandardBadge = "Standard",
                    ElevateBtn = "Elevate",
                    ReadyStatus = "Ready",
                    BusyStatus = "Running task...",
                    CancelBtn = "Cancel",

                    DashHeroTitle = "Sakura Command Center",
                    DashHeroSub = "Single-source PowerShell engine wrapped in a responsive Sakura Clay desktop surface.",
                    DashRefresh = "Refresh All",
                    DashAdapter = "Active Adapter",
                    DashDns = "IPv4 DNS",
                    DashTask = "Auto DNS Task",
                    DashRuntime = "Environment",
                    DashQuickTitle = "Quick Actions",
                    QuickAutoDnsTitle = "Auto Lowest-Ping DNS",
                    QuickAutoDnsSub = "Compare Google 8.8.8.8 vs Cloudflare 1.1.1.1",
                    QuickCleanTitle = "Recommended Safe Cleanup",
                    QuickCleanSub = "Temp (>24h), shader & safe Windows caches",
                    QuickThrottleTitle = "Network Throttle Audit",
                    QuickThrottleSub = "Inspect 7 Windows bandwidth bottlenecks",
                    QuickCs2Title = "CS2 Readiness Check",
                    QuickCs2Sub = "Hardware, GPU preference & NVIDIA DRS audit",

                    NetTitle = "Network & DNS Optimizer",
                    NetSub = "Measure real IPv4 DNS latency from your active adapter and schedule automatic logon selection.",
                    NetAutoBtn = "Auto Benchmark & Apply",
                    NetGoogleBtn = "Force Google DNS",
                    NetCloudflareBtn = "Force Cloudflare DNS",
                    NetResetBtn = "Reset to DHCP / Auto",
                    NetFlushBtn = "Flush DNS Cache",
                    NetTaskCreateBtn = "Create Logon Task (+30s)",
                    NetTaskRemoveBtn = "Remove Logon Task",
                    NetProbeCardTitle = "Live IPv4 DNS Benchmark (6 samples each)",
                    NetTaskCardTitle = "Logon Scheduled Task & Cache Maintenance",
                    NetGoogleLabel = "Google DNS (8.8.8.8 / 8.8.4.4)",
                    NetCloudflareLabel = "Cloudflare DNS (1.1.1.1 / 1.0.0.1)",
                    NetAwaitingProbe = "Click Auto Benchmark to compare Google vs Cloudflare latency from your active network adapter.",

                    CleanTitle = "Cleanup Center (3 Safety Tiers)",
                    CleanSub = "Same 15 protected cleanup targets with junction checks, locked-file resilience, and explicit risk gates.",
                    CleanDetailedToggle = "Detailed file paths in logs",
                    CleanSafeHeader = "Safe Cleanup (Runs directly with retention rules)",
                    CleanConfirmHeader = "Confirmation Required",
                    CleanAdvancedHeader = "Advanced Maintenance (Requires typing CONFIRM)",
                    CleanRunBtn = "Run Cleanup",
                    CleanLastRunTitle = "Latest Cleanup Summary",
                    CleanMetricsFmt = "Checked {0} files ({1} dirs) • Deleted {2} files ({3} dirs) • Preserved {4} • Skipped {5} • {6}s",

                    ThrTitle = "Windows Network Throttling Diagnostic",
                    ThrSub = "Audits 7 throughput settings with verified backup & atomic restore.",
                    ThrHealthLabel = "Throughput Health",
                    ThrOptimizeBtn = "1-Click Optimize (Auto Backup)",
                    ThrRestoreBtn = "Restore Previous Baseline",
                    ThrRescanBtn = "Rescan Settings",
                    ThrBackupPresent = "Verified backup ready to restore",
                    ThrBackupRestored = "Latest backup already restored",
                    ThrBackupMissing = "No backup created yet",
                    ThrCurrentLabel = "Current",
                    ThrOptimalLabel = "Optimal",

                    Cs2Title = "CS2 Preparation (Windows / NVIDIA / Discord)",
                    Cs2Sub = "Persistent per-game registry + NVIDIA DRS settings and IFEO launch priorities with full rollback journal.",
                    Cs2ExeLabel = "CS2 Executable (cs2.exe)",
                    Cs2BrowseExe = "Browse cs2.exe",
                    Cs2DetectRefresh = "Inspect Status",
                    Cs2PlanBtn = "Preview Apply Plan",
                    Cs2OptimizeBtn = "Apply Persistent Prep (APPLY)",
                    Cs2PriorityPlanBtn = "Preview Priority Plan",
                    Cs2PriorityApplyBtn = "Set CS2 + Discord Priority (APPLY)",
                    Cs2PriorityRestoreBtn = "Restore Launch Priority Only",
                    Cs2RestoreAllBtn = "Restore All CS2 Settings",
                    Cs2AuditTitle = "Read-Only NVIDIA .nip Profile Auditor",
                    Cs2BrowseNip = "Select .nip File",
                    Cs2TipsTitle = "CS2 / Discord / FACEIT Measurement Tips",
                    Cs2ApprovedBadge = "Reviewed",
                    Cs2ExcludedBadge = "Excluded / Preserved",

                    ToolsTitle = "Optional External Utilities",
                    ToolsSub = "Official GitHub/WinGet verified helpers. Nothing is bundled or run without explicit confirmation.",
                    WinUtilTitle = "Chris Titus WinUtil",
                    WinUtilDesc = "Opens official upstream winutil from christitus.com in an elevated PowerShell window.",
                    WinUtilLaunch = "Open WinUtil (Confirm)",
                    MoleTitle = "Mole CLI for Windows",
                    MoleDesc = "Free disk cleanup & analyzer CLI (tw93/Mole) with SHA-256 verified release downloads.",
                    DebloatTitle = "Win11Debloat",
                    DebloatDesc = "Portable Raphire/Win11Debloat manager with -WhatIf preview and ownership-safe removal.",
                    ToolOpen = "Open",
                    ToolPreview = "Dry-Run / Preview",
                    ToolAnalyze = "Analyze Disk",
                    ToolCheckUpdate = "Check Updates",
                    ToolInstall = "Install",
                    ToolUpdate = "Update",
                    ToolRemove = "Uninstall",
                    ToolOpenCliManager = "CLI Manager",
                    ToolInstalledBadge = "Installed",
                    ToolMissingBadge = "Not Installed",
                    ToolStatusUpToDateFmt = "Up to date ({0})",
                    ToolStatusUpdateAvailFmt = "Update available: {1} (installed: {0}) — click Update below",
                    ToolStatusNotInstalledFmt = "Not installed • Latest GitHub release: {0}",
                    ToolStatusUnknownVerFmt = "Latest release: {0} (cannot read installed version to compare)",
                    ToolStatusCheckFailedFmt = "Update check failed: {0}",
                    ToolUpdateNowFmt = "Update ({0} -> {1})",

                    ModalConfirm = "Confirm Action",
                    ModalCancel = "Cancel",
                    ModalTypePromptFmt = "Type {0} exactly to unlock this action:",
                    ModalYesPrompt = "Please verify the scope below before proceeding:",
                    ModalAdminTitle = "Administrator Privileges Required",
                    ModalAdminBody = "This system action modifies Windows DNS, Registry, Services, or Driver profiles. Relaunch NetBoost GUI as Administrator now?",
                    ModalAdminConfirm = "Relaunch as Admin",

                    BadgeOptimal = "OPTIMAL",
                    BadgeWarning = "WARNING",
                    BadgeThrottled = "THROTTLED",
                    BadgeInfo = "INFO"
                };
            }

            return new UiStrings
            {
                AppTitle = "NetBoost Command Center",
                AppSubtitle = "Sakura Clay Edition • Mạng, Dọn dẹp & CS2",
                NavDashboard = "Tổng quan",
                NavNetwork = "Mạng & DNS",
                NavCleanup = "Trung tâm Dọn dẹp",
                NavThrottle = "Bóp nghẽn Băng thông",
                NavCs2 = "Chuẩn bị CS2",
                NavTools = "Công cụ Mở rộng",

                ModeLightLabel = "Hồng Sáng",
                ModeDarkLabel = "Hồng Đêm",
                OpenTerminalBtn = "Terminal",
                ConsoleToggleBtn = "Nhật ký chạy",
                ConsoleHideBtn = "Ẩn nhật ký",
                ConsoleTitle = "Luồng thực thi trực tiếp (Live Log)",
                ConsoleClear = "Xóa log",
                AdminBadge = "Admin",
                StandardBadge = "Chuẩn (User)",
                ElevateBtn = "Cấp Admin",
                ReadyStatus = "Sẵn sàng",
                BusyStatus = "Đang xử lý...",
                CancelBtn = "Hủy tác vụ",

                DashHeroTitle = "Trung tâm Điều khiển Sakura",
                DashHeroSub = "Toàn bộ lõi an toàn PowerShell được gói gọn trong giao diện Claymorphism mượt mà.",
                DashRefresh = "Làm mới toàn bộ",
                DashAdapter = "Card mạng chính",
                DashDns = "DNS IPv4 hiện tại",
                DashTask = "Lịch Auto DNS",
                DashRuntime = "Môi trường Windows",
                DashQuickTitle = "Thao tác nhanh",
                QuickAutoDnsTitle = "Auto đo & chọn DNS nhanh nhất",
                QuickAutoDnsSub = "So sánh ping Google 8.8.8.8 vs Cloudflare 1.1.1.1",
                QuickCleanTitle = "Dọn dẹp an toàn đề xuất",
                QuickCleanSub = "Temp (>24h), Shader Game & cache Windows an toàn",
                QuickThrottleTitle = "Kiểm tra bóp nghẽn mạng",
                QuickThrottleSub = "Quét 7 thiết lập giới hạn băng thông Windows",
                QuickCs2Title = "Kiểm tra sẵn sàng CS2",
                QuickCs2Sub = "Phần cứng, ưu tiên GPU & cấu hình NVIDIA DRS",

                NetTitle = "Tối ưu Mạng & DNS",
                NetSub = "Đo độ trễ IPv4 thực tế từ card mạng chính và tự động đặt DNS khi khởi động Windows.",
                NetAutoBtn = "Tự đo & Áp dụng DNS tốt nhất",
                NetGoogleBtn = "Đặt Google DNS",
                NetCloudflareBtn = "Đặt Cloudflare DNS",
                NetResetBtn = "Đặt lại DHCP / Auto",
                NetFlushBtn = "Xóa bộ nhớ đệm DNS (Flush)",
                NetTaskCreateBtn = "Tạo lịch Auto DNS (+30s logon)",
                NetTaskRemoveBtn = "Xóa lịch Auto DNS",
                NetProbeCardTitle = "So sánh Ping IPv4 trực tiếp (6 mẫu mỗi bên)",
                NetTaskCardTitle = "Lịch tự động & Bảo trì DNS Cache",
                NetGoogleLabel = "Google DNS (8.8.8.8 / 8.8.4.4)",
                NetCloudflareLabel = "Cloudflare DNS (1.1.1.1 / 1.0.0.1)",
                NetAwaitingProbe = "Nhấn 'Tự đo & Áp dụng DNS' để kiểm tra độ trễ thực tế giữa Google và Cloudflare.",

                CleanTitle = "Trung tâm Dọn dẹp (3 Cấp độ An toàn)",
                CleanSub = "Bảo toàn 15 mục tiêu chuẩn xác, chặn liên kết symlink, xử lý tệp khóa và phân tách xác nhận rõ ràng.",
                CleanDetailedToggle = "Hiện đường dẫn tệp chi tiết trong nhật ký",
                CleanSafeHeader = "Dọn dẹp An toàn (Chạy ngay theo quy tắc giữ tệp mới)",
                CleanConfirmHeader = "Cần Xác nhận",
                CleanAdvancedHeader = "Dọn dẹp Nâng cao (Phải nhập đúng chữ CONFIRM)",
                CleanRunBtn = "Chạy dọn dẹp",
                CleanLastRunTitle = "Kết quả lượt dọn dẹp gần nhất",
                CleanMetricsFmt = "Đã quét {0} tệp ({1} thư mục) • Đã xóa {2} tệp ({3} thư mục) • Giữ lại {4} • Bỏ qua {5} • {6}s",

                ThrTitle = "Chẩn đoán Bóp nghẽn Băng thông Windows",
                ThrSub = "Kiểm tra 7 thiết lập băng thông cùng cơ chế sao lưu & khôi phục nguyên bản.",
                ThrHealthLabel = "Điểm tối ưu băng thông",
                ThrOptimizeBtn = "1-Click Tối ưu (Tự sao lưu)",
                ThrRestoreBtn = "Khôi phục cấu hình cũ",
                ThrRescanBtn = "Quét lại ngay",
                ThrBackupPresent = "Đã có bản sao lưu hợp lệ để khôi phục",
                ThrBackupRestored = "Bản sao lưu gần nhất đã được khôi phục",
                ThrBackupMissing = "Chưa tạo bản sao lưu nào",
                ThrCurrentLabel = "Hiện tại",
                ThrOptimalLabel = "Mức tối ưu",

                Cs2Title = "Chuẩn bị chơi CS2 (Windows / NVIDIA / Discord)",
                Cs2Sub = "Áp dụng cố định vào Registry & NVIDIA DRS + IFEO Launch Priority kèm nhật ký hoàn tác từng bước.",
                Cs2ExeLabel = "Đường dẫn CS2 (cs2.exe)",
                Cs2BrowseExe = "Chọn cs2.exe",
                Cs2DetectRefresh = "Kiểm tra trạng thái",
                Cs2PlanBtn = "Xem trước Kế hoạch",
                Cs2OptimizeBtn = "Áp dụng Tối ưu CS2 (APPLY)",
                Cs2PriorityPlanBtn = "Xem Kế hoạch Ưu tiên",
                Cs2PriorityApplyBtn = "Bật Ưu tiên CS2 + Discord (APPLY)",
                Cs2PriorityRestoreBtn = "Khôi phục riêng Ưu tiên mở",
                Cs2RestoreAllBtn = "Khôi phục Toàn bộ CS2",
                Cs2AuditTitle = "Kiểm tra File .nip NVIDIA (Chỉ đọc)",
                Cs2BrowseNip = "Chọn file .nip",
                Cs2TipsTitle = "Hướng dẫn đo & kiểm chứng CS2 / Discord / FACEIT",
                Cs2ApprovedBadge = "Đạt chuẩn",
                Cs2ExcludedBadge = "Bỏ qua / Giữ nguyên",

                ToolsTitle = "Công cụ Mở rộng Tùy chọn",
                ToolsSub = "Tích hợp chính chủ có kiểm tra mã băm SHA-256. Không tự chạy khi chưa có xác nhận.",
                WinUtilTitle = "Chris Titus WinUtil",
                WinUtilDesc = "Mở công cụ tối ưu nguồn mở từ christitus.com trong cửa sổ PowerShell riêng có quyền Admin.",
                WinUtilLaunch = "Mở WinUtil (Xác nhận)",
                MoleTitle = "Mole CLI cho Windows",
                MoleDesc = "Công cụ phân tích dung lượng & dọn dẹp (tw93/Mole), tự động kiểm tra chữ ký SHA-256 khi tải.",
                DebloatTitle = "Win11Debloat (Raphire)",
                DebloatDesc = "Quản lý bản portable kèm chế độ xem thử -WhatIf và gỡ bỏ sạch tệp do NetBoost quản lý.",
                ToolOpen = "Mở công cụ",
                ToolPreview = "Chạy thử / Preview",
                ToolAnalyze = "Phân tích ổ đĩa",
                ToolCheckUpdate = "Kiểm tra bản mới",
                ToolInstall = "Cài đặt",
                ToolUpdate = "Cập nhật",
                ToolRemove = "Gỡ cài đặt",
                ToolOpenCliManager = "Trình quản lý CLI",
                ToolInstalledBadge = "Đã cài",
                ToolMissingBadge = "Chưa cài",
                ToolStatusUpToDateFmt = "Đang ở phiên bản mới nhất ({0})",
                ToolStatusUpdateAvailFmt = "Có bản mới {1} (đang dùng {0}) — nên cập nhật",
                ToolStatusNotInstalledFmt = "Chưa cài đặt • Bản mới nhất trên GitHub: {0}",
                ToolStatusUnknownVerFmt = "Bản mới nhất: {0} (không đọc được phiên bản đã cài để so sánh)",
                ToolStatusCheckFailedFmt = "Không thể kiểm tra phiên bản: {0}",
                ToolUpdateNowFmt = "Cập nhật ({0} -> {1})",

                ModalConfirm = "Xác nhận thực hiện",
                ModalCancel = "Hủy bỏ",
                ModalTypePromptFmt = "Nhập chính xác từ {0} để mở khóa thao tác này:",
                ModalYesPrompt = "Vui lòng kiểm tra kỹ phạm vi dưới đây trước khi tiếp tục:",
                ModalAdminTitle = "Cần quyền Administrator",
                ModalAdminBody = "Thao tác này cần thay đổi DNS, Registry, Dịch vụ Windows hoặc cấu hình NVIDIA. Khởi động lại giao diện NetBoost với quyền Admin ngay bây giờ?",
                ModalAdminConfirm = "Mở lại với quyền Admin",

                BadgeOptimal = "TỐI ƯU",
                BadgeWarning = "CẢNH BÁO",
                BadgeThrottled = "BÓP NGHẼN",
                BadgeInfo = "THÔNG TIN"
            };
        }
    }
}
