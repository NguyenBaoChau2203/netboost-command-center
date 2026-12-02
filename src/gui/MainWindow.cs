using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Shell;
using System.Windows.Threading;
using Microsoft.Win32;

namespace NetBoostGui
{
    public sealed class MainWindow : Window
    {
        private readonly string _applicationRoot;
        private readonly BitmapImage _mascotBitmap;

        private ThemeMode _currentTheme;
        private UiLanguage _currentLanguage;
        private string _currentPage;
        private bool _detailedCleanupLogs;
        private bool _consoleVisible;
        private bool _isBusy;
        private CancellationTokenSource _activeCts;

        private Border _outerWindowFrame;
        private Border _innerClippedSurface;
        private Grid _headerBar;
        private TextBlock _headerTitleTb;
        private TextBlock _headerSubTb;
        private Border _adminPill;
        private TextBlock _adminPillText;
        private Button _elevateHeaderBtn;
        private Button _langToggleBtn;
        private Button _themeToggleBtn;
        private Button _terminalBtn;
        private Button _consoleToggleBtn;

        private readonly Dictionary<string, Button> _navButtons = new Dictionary<string, Button>();
        private ContentControl _pageHost;
        private Border _consoleDrawer;
        private TextBlock _consoleTitleTb;
        private TextBox _consoleOutputBox;
        private ScrollViewer _consoleScroll;
        private Button _consoleClearBtn;

        private Border _progressBarFill;
        private Border _progressTrack;
        private Grid _spinnerContainer;
        private RotateTransform _spinnerRotate;
        private TextBlock _statusLabelTb;
        private TextBlock _elapsedTb;
        private Button _cancelTaskBtn;
        private DispatcherTimer _activityTimer;
        private Stopwatch _activityWatch;
        private int _currentProgressPct;

        // Cached state from PowerShell bridge (or preview telemetry)
        private Dictionary<string, object> _dashboardData;
        private Dictionary<string, object> _dnsProbeData;
        private Dictionary<string, object> _cleanupCatalogData;
        private Dictionary<string, object> _lastCleanupResult;
        private Dictionary<string, object> _throttleData;
        private Dictionary<string, object> _cs2StatusData;
        private Dictionary<string, object> _cs2PlanData;
        private Dictionary<string, object> _cs2NipAuditData;
        private Dictionary<string, object> _toolsData;
        private Dictionary<string, object> _moleCheckData;
        private Dictionary<string, object> _debloatCheckData;
        private string _selectedCs2ExePath = string.Empty;

        public MainWindow(
            string applicationRoot,
            bool autoLoadOnStartup,
            ThemeMode? initialTheme,
            UiLanguage? initialLanguage)
        {
            _applicationRoot = string.IsNullOrEmpty(applicationRoot)
                ? BridgeClient.ResolveApplicationRoot()
                : applicationRoot;

            GuiUserPreferences saved = GuiSettingsStore.Load();
            if (initialTheme.HasValue)
            {
                _currentTheme = initialTheme.Value;
            }
            else
            {
                _currentTheme = string.Equals(saved.Theme, "SakuraDark", StringComparison.OrdinalIgnoreCase)
                    ? ThemeMode.SakuraDark
                    : ThemeMode.SakuraLight;
            }

            if (initialLanguage.HasValue)
            {
                _currentLanguage = initialLanguage.Value;
            }
            else
            {
                _currentLanguage = string.Equals(saved.Language, "EN", StringComparison.OrdinalIgnoreCase)
                    ? UiLanguage.EN
                    : UiLanguage.VI;
            }

            _detailedCleanupLogs = saved.DetailedCleanupLogs;
            _currentPage = "dashboard";
            _mascotBitmap = ClayControls.LoadMascotBitmap(_applicationRoot);

            ConfigureWindow();
            ThemeManager.ApplyTheme(this.Resources, _currentTheme);
            BuildVisualTree();
            UpdateChromeTextAndThemeIndicators();
            RenderCurrentPage(false);

            if (autoLoadOnStartup)
            {
                this.Loaded += delegate
                {
                    RefreshInitialData();
                };
            }
        }

        public ThemeMode CurrentTheme
        {
            get { return _currentTheme; }
        }

        public UiLanguage CurrentLanguage
        {
            get { return _currentLanguage; }
        }

        public string CurrentPage
        {
            get { return _currentPage; }
        }

        public void SetTheme(ThemeMode mode)
        {
            _currentTheme = mode;
            ThemeManager.ApplyTheme(this.Resources, _currentTheme);
            GuiSettingsStore.Save(_currentTheme, _currentLanguage, _detailedCleanupLogs);
            UpdateChromeTextAndThemeIndicators();
            UpdateNavStyles();
            RenderCurrentPage(false);
        }

        public void SetLanguage(UiLanguage lang)
        {
            _currentLanguage = lang;
            GuiSettingsStore.Save(_currentTheme, _currentLanguage, _detailedCleanupLogs);
            UpdateChromeTextAndThemeIndicators();
            UpdateNavStyles();
            RenderCurrentPage(false);
        }

        public void NavigateTo(string pageKey)
        {
            if (string.IsNullOrEmpty(pageKey))
            {
                return;
            }
            _currentPage = pageKey;
            UpdateNavStyles();
            RenderCurrentPage(true);

            // Auto-fetch missing page data asynchronously on first visit when live
            if (!_isBusy && this.IsLoaded)
            {
                if (pageKey == "cleanup" && _cleanupCatalogData == null)
                {
                    LoadCleanupCatalog();
                }
                else if (pageKey == "throttle" && _throttleData == null)
                {
                    LoadThrottleStatus();
                }
                else if (pageKey == "cs2" && _cs2StatusData == null)
                {
                    LoadCs2Status();
                }
                else if (pageKey == "tools" && _toolsData == null)
                {
                    LoadToolsStatus();
                }
            }
        }

        public void PopulatePreviewTelemetry()
        {
            _dashboardData = new Dictionary<string, object>();
            _dashboardData["Ok"] = true;
            _dashboardData["IsAdmin"] = true;
            _dashboardData["AdapterFound"] = true;
            _dashboardData["AdapterName"] = "Intel(R) Ethernet Controller I225-V";
            _dashboardData["AdapterStatus"] = "Up";
            _dashboardData["InterfaceIndex"] = 16;
            _dashboardData["Ipv4Source"] = "192.168.1.33";
            _dashboardData["DnsText"] = "1.1.1.1, 1.0.0.1";
            _dashboardData["TaskStatus"] = "Ready";
            _dashboardData["WindowsVersion"] = "10.0.26300.0";
            _dashboardData["PowerShellVersion"] = "5.1.26100.1";

            _dnsProbeData = new Dictionary<string, object>();
            _dnsProbeData["Ok"] = true;
            _dnsProbeData["Winner"] = "Cloudflare";
            _dnsProbeData["GoogleAvgMs"] = 14.2;
            _dnsProbeData["GoogleMinMs"] = 12.8;
            _dnsProbeData["GoogleLoss"] = 0;
            _dnsProbeData["CloudflareAvgMs"] = 6.4;
            _dnsProbeData["CloudflareMinMs"] = 5.9;
            _dnsProbeData["CloudflareLoss"] = 0;
            _dnsProbeData["Message"] = _currentLanguage == UiLanguage.EN
                ? "Cloudflare is faster: 6.4 ms vs 14.2 ms"
                : "Cloudflare nhanh hơn: 6.4 ms vs 14.2 ms";

            _cleanupCatalogData = new Dictionary<string, object>();
            List<object> actions = new List<object>();
            actions.Add(MakePreviewCleanup("1", "safe", "User & Windows Temp (>24h)", "Tệp tạm Người dùng & Windows (>24 giờ)", "Deletes only temporary files older than 24h.", "Chỉ xóa tệp tạm cũ hơn 24 giờ.", "none", "Low / Thấp", "24h"));
            actions.Add(MakePreviewCleanup("2", "safe", "Game & Graphics Caches", "Cache Game & Đồ họa", "DirectX, NVIDIA & Steam shader caches.", "Xóa cache shader DirectX, NVIDIA và Steam.", "none", "Medium / TB", "Policy"));
            actions.Add(MakePreviewCleanup("3", "safe", "Basic Windows Caches", "Cache Windows cơ bản", "Thumbnails, INetCache, Delivery Optimization & Font Cache.", "Thumbnail, INetCache, Delivery Optimization & Font Cache.", "none", "Low / Thấp", "Policy"));
            actions.Add(MakePreviewCleanup("4", "safe", "Recommended Safe Cleanup", "Nhóm dọn dẹp an toàn đề xuất", "Runs groups 1, 2 and 3; preserves Recycle Bin & dumps.", "Chạy mục 1, 2, 3; không chạm Thùng rác hay crash dumps.", "none", "Medium / TB", "Policy"));
            actions.Add(MakePreviewCleanup("5", "confirmed", "Application Crash Dumps", "Crash dumps ứng dụng", "Removes Local\\CrashDumps diagnostic files.", "Xóa dữ liệu chẩn đoán lỗi ứng dụng trong CrashDumps.", "y", "High / Cao", "Manual"));
            actions.Add(MakePreviewCleanup("6", "confirmed", "Empty Recycle Bin", "Làm trống Thùng rác", "Permanently clears Windows Recycle Bin.", "Xóa vĩnh viễn nội dung hiện có trong Thùng rác Windows.", "y", "High / Cao", "Manual"));
            actions.Add(MakePreviewCleanup("7", "advanced", "Windows Component Store (DISM)", "Windows Component Store (DISM)", "DISM /StartComponentCleanup without ResetBase.", "Dùng DISM /StartComponentCleanup, không dùng ResetBase.", "CONFIRM", "Medium / TB", "DISM"));
            actions.Add(MakePreviewCleanup("8", "advanced", "Windows Update Downloads", "Windows Update downloads", "Clears SoftwareDistribution\\Download and restores wuauserv/BITS.", "Dọn SoftwareDistribution\\Download và khôi phục dịch vụ Update.", "CONFIRM", "High / Cao", "Services"));
            actions.Add(MakePreviewCleanup("9", "advanced", "Old Windows Prefetch (.pf >30d)", "Windows Prefetch cũ (.pf >30 ngày)", "Deletes .pf files >30 days; preserves ReadyBoot & Layout.ini.", "Chỉ xóa tệp .pf cũ hơn 30 ngày; giữ ReadyBoot & Layout.ini.", "CONFIRM", "Medium / TB", "30d"));
            _cleanupCatalogData["Actions"] = actions.ToArray();

            _throttleData = new Dictionary<string, object>();
            _throttleData["TotalCount"] = 7;
            _throttleData["OptimalCount"] = 5;
            _throttleData["IssueCount"] = 2;
            _throttleData["HasBackup"] = true;
            _throttleData["BackupValid"] = true;
            _throttleData["BackupRestored"] = false;
            _throttleData["SummaryText"] = _currentLanguage == UiLanguage.EN
                ? "Found 2 setting(s) restricting network bandwidth or causing latency."
                : "Phát hiện 2 thiết lập đang làm hạn chế băng thông hoặc gây độ trễ.";
            List<object> tItems = new List<object>();
            tItems.Add(MakePreviewThrottle("network-throttling-index", "NetworkThrottlingIndex", "Throttled", "10 (Default)", "4294967295", "Multimedia packet throttling during audio/video playback"));
            tItems.Add(MakePreviewThrottle("system-responsiveness", "SystemResponsiveness", "Throttled", "20%", "10%", "Background CPU reservation percentage"));
            tItems.Add(MakePreviewThrottle("tcp-autotuning", "TCP Window Auto-Tuning", "Optimal", "Normal", "Normal", "High-speed TCP receive window scaling"));
            tItems.Add(MakePreviewThrottle("receive-side-scaling", "Receive-Side Scaling (RSS)", "Optimal", "Enabled", "Enabled", "Multi-core packet distribution"));
            tItems.Add(MakePreviewThrottle("qos-limit", "QoS NonBestEffortLimit", "Optimal", "Not configured", "Preserve QoS", "Preserves user QoS reservations cleanly"));
            tItems.Add(MakePreviewThrottle("delivery-optimization", "Delivery Optimization (WUDO)", "Optimal", "0 (HTTP Only)", "0", "P2P Windows Update upload throttling"));
            tItems.Add(MakePreviewThrottle("link-speed", "Adapter Link Speed", "Optimal", "1.0 Gbps", "1 Gbps+", "Negotiated Ethernet link rate"));
            _throttleData["Items"] = tItems.ToArray();

            _toolsData = new Dictionary<string, object>();
            Dictionary<string, object> pMole = new Dictionary<string, object>();
            pMole["Installed"] = true;
            pMole["Version"] = "1.10.0";
            pMole["Root"] = "C:\\Users\\NetBoost\\Programs\\MoleCLI";
            _toolsData["Mole"] = pMole;

            Dictionary<string, object> pDeb = new Dictionary<string, object>();
            pDeb["Installed"] = true;
            pDeb["VersionText"] = "2026.09.15";
            pDeb["Root"] = "C:\\Users\\NetBoost\\Programs\\Win11Debloat";
            pDeb["Managed"] = true;
            pDeb["PreviewSupported"] = true;
            _toolsData["Win11Debloat"] = pDeb;

            _moleCheckData = new Dictionary<string, object>();
            _moleCheckData["Ok"] = true;
            _moleCheckData["Installed"] = true;
            _moleCheckData["InstalledVersion"] = "1.10.0";
            _moleCheckData["LatestVersion"] = "1.10.0";
            _moleCheckData["UpdateAvailable"] = false;
            _moleCheckData["VersionUnknown"] = false;

            _debloatCheckData = new Dictionary<string, object>();
            _debloatCheckData["Ok"] = true;
            _debloatCheckData["Installed"] = true;
            _debloatCheckData["InstalledVersion"] = "2026.09.15";
            _debloatCheckData["LatestTag"] = "2026.10.30";
            _debloatCheckData["UpdateAvailable"] = true;
            _debloatCheckData["VersionUnknown"] = false;

            RenderCurrentPage(false);
        }

        private Dictionary<string, object> MakePreviewCleanup(string key, string sec, string enLabel, string viLabel, string enDesc, string viDesc, string conf, string risk, string ret)
        {
            Dictionary<string, object> d = new Dictionary<string, object>();
            d["Key"] = key;
            d["Section"] = sec;
            d["Label"] = _currentLanguage == UiLanguage.EN ? enLabel : viLabel;
            d["Description"] = _currentLanguage == UiLanguage.EN ? enDesc : viDesc;
            d["Confirmation"] = conf;
            d["Risk"] = risk;
            d["Retention"] = ret;
            d["Targets"] = new object[0];
            return d;
        }

        private Dictionary<string, object> MakePreviewThrottle(string id, string name, string status, string disp, string opt, string desc)
        {
            Dictionary<string, object> d = new Dictionary<string, object>();
            d["Id"] = id;
            d["Name"] = name;
            d["Status"] = status;
            d["DisplayVal"] = disp;
            d["OptimalVal"] = opt;
            d["Description"] = desc;
            return d;
        }

        private void ConfigureWindow()
        {
            this.Title = "NetBoost Command Center";
            this.Width = 1280;
            this.Height = 800;
            this.MinWidth = 1040;
            this.MinHeight = 680;
            this.WindowStyle = WindowStyle.None;
            this.AllowsTransparency = true;
            this.Background = Brushes.Transparent;
            this.WindowStartupLocation = WindowStartupLocation.CenterScreen;
            this.FontFamily = new FontFamily("Segoe UI");

            if (_mascotBitmap != null)
            {
                this.Icon = _mascotBitmap;
            }

            WindowChrome chrome = new WindowChrome();
            chrome.CaptionHeight = 0;
            chrome.GlassFrameThickness = new Thickness(0);
            chrome.ResizeBorderThickness = new Thickness(8);
            chrome.CornerRadius = new CornerRadius(28);
            WindowChrome.SetWindowChrome(this, chrome);

            this.StateChanged += delegate
            {
                if (_outerWindowFrame != null)
                {
                    _outerWindowFrame.Margin = this.WindowState == WindowState.Maximized
                        ? new Thickness(0)
                        : new Thickness(14);
                    _outerWindowFrame.CornerRadius = this.WindowState == WindowState.Maximized
                        ? new CornerRadius(0)
                        : new CornerRadius(28);
                }
            };
        }

        private void BuildVisualTree()
        {
            _outerWindowFrame = new Border();
            _outerWindowFrame.CornerRadius = new CornerRadius(28);
            _outerWindowFrame.Margin = new Thickness(14);
            _outerWindowFrame.BorderThickness = new Thickness(2);
            _outerWindowFrame.SetResourceReference(Border.BackgroundProperty, "CanvasBrush");
            _outerWindowFrame.SetResourceReference(Border.BorderBrushProperty, "CardBorderBrush");

            DropShadowEffect frameShadow = new DropShadowEffect();
            frameShadow.BlurRadius = 28;
            frameShadow.ShadowDepth = 8;
            frameShadow.Direction = 300;
            frameShadow.Color = Color.FromRgb(0xCA, 0x78, 0x9C);
            frameShadow.Opacity = 0.25;
            ThemeManager.RegisterCardShadow(frameShadow);
            _outerWindowFrame.Effect = frameShadow;

            _innerClippedSurface = new Border();
            _innerClippedSurface.CornerRadius = new CornerRadius(26);
            _innerClippedSurface.ClipToBounds = true;
            _innerClippedSurface.SizeChanged += delegate
            {
                double r = this.WindowState == WindowState.Maximized ? 0 : 26;
                _innerClippedSurface.Clip = new RectangleGeometry(
                    new Rect(0, 0, _innerClippedSurface.ActualWidth, _innerClippedSurface.ActualHeight),
                    r,
                    r);
            };

            Grid surfaceStack = new Grid();
            surfaceStack.Children.Add(ClayControls.CreateSakuraBackdrop());

            Grid chromeLayout = new Grid();
            chromeLayout.Margin = new Thickness(20, 16, 20, 14);
            chromeLayout.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            chromeLayout.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
            chromeLayout.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            chromeLayout.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

            BuildHeader(chromeLayout);
            BuildBody(chromeLayout);
            BuildConsoleDrawer(chromeLayout);
            BuildStatusFooter(chromeLayout);

            surfaceStack.Children.Add(chromeLayout);
            _innerClippedSurface.Child = surfaceStack;
            _outerWindowFrame.Child = _innerClippedSurface;
            this.Content = _outerWindowFrame;
        }

        private void BuildHeader(Grid parent)
        {
            _headerBar = new Grid();
            _headerBar.Margin = new Thickness(0, 0, 0, 14);
            _headerBar.Background = Brushes.Transparent;
            _headerBar.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            _headerBar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            _headerBar.MouseLeftButtonDown += delegate(object sender, MouseButtonEventArgs e)
            {
                if (e.ClickCount == 2)
                {
                    ToggleMaximize();
                }
                else if (e.ButtonState == MouseButtonState.Pressed && !(e.OriginalSource is Button))
                {
                    try { this.DragMove(); } catch { }
                }
            };

            // Left Brand Cluster
            StackPanel brandRow = new StackPanel();
            brandRow.Orientation = Orientation.Horizontal;
            brandRow.VerticalAlignment = VerticalAlignment.Center;

            Border mascotBadge = new Border();
            mascotBadge.Width = 44;
            mascotBadge.Height = 44;
            mascotBadge.CornerRadius = new CornerRadius(15);
            mascotBadge.Margin = new Thickness(0, 0, 12, 0);
            mascotBadge.SetResourceReference(Border.BackgroundProperty, "AccentSoftBrush");
            mascotBadge.SetResourceReference(Border.BorderBrushProperty, "CardBorderBrush");
            mascotBadge.BorderThickness = new Thickness(1.5);
            mascotBadge.ClipToBounds = true;

            if (_mascotBitmap != null)
            {
                Image img = new Image();
                img.Source = _mascotBitmap;
                img.Stretch = Stretch.UniformToFill;
                RenderOptions.SetBitmapScalingMode(img, BitmapScalingMode.HighQuality);
                mascotBadge.Child = img;
            }
            else
            {
                mascotBadge.Child = ClayControls.MakeIcon(Icons.SakuraBlossom, 24, "AccentSoftTextBrush");
            }
            brandRow.Children.Add(mascotBadge);

            StackPanel titleStack = new StackPanel();
            titleStack.VerticalAlignment = VerticalAlignment.Center;

            StackPanel topTitleLine = new StackPanel();
            topTitleLine.Orientation = Orientation.Horizontal;

            _headerTitleTb = new TextBlock();
            _headerTitleTb.FontSize = 18;
            _headerTitleTb.FontWeight = FontWeights.Bold;
            _headerTitleTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            topTitleLine.Children.Add(_headerTitleTb);

            Border verBadge = ClayControls.CreateBadge("v1.3.0", "AccentSoftBrush", "AccentSoftTextBrush");
            verBadge.Margin = new Thickness(10, 0, 8, 0);
            topTitleLine.Children.Add(verBadge);

            _adminPill = new Border();
            _adminPill.CornerRadius = new CornerRadius(12);
            _adminPill.Padding = new Thickness(10, 4, 10, 4);
            _adminPill.VerticalAlignment = VerticalAlignment.Center;
            _adminPillText = new TextBlock();
            _adminPillText.FontSize = 11.5;
            _adminPillText.FontWeight = FontWeights.Bold;
            _adminPill.Child = _adminPillText;
            topTitleLine.Children.Add(_adminPill);

            titleStack.Children.Add(topTitleLine);

            _headerSubTb = new TextBlock();
            _headerSubTb.FontSize = 12;
            _headerSubTb.Margin = new Thickness(0, 2, 0, 0);
            _headerSubTb.SetResourceReference(TextBlock.ForegroundProperty, "TextMutedBrush");
            titleStack.Children.Add(_headerSubTb);

            brandRow.Children.Add(titleStack);
            brandRow.Margin = new Thickness(0, 0, 16, 0);
            Grid.SetColumn(brandRow, 0);
            _headerBar.Children.Add(brandRow);

            // Right Controls Row
            StackPanel rightControls = new StackPanel();
            rightControls.Orientation = Orientation.Horizontal;
            rightControls.VerticalAlignment = VerticalAlignment.Center;

            _elevateHeaderBtn = ClayControls.CreateClayButton(
                string.Empty,
                Icons.Shield,
                ClayButtonKind.Primary,
                delegate { RequestElevation(); },
                15,
                new Thickness(12, 7, 12, 7));
            _elevateHeaderBtn.Margin = new Thickness(0, 0, 8, 0);
            rightControls.Children.Add(_elevateHeaderBtn);

            _langToggleBtn = ClayControls.CreateClayButton(
                "VI / EN",
                null,
                ClayButtonKind.Soft,
                delegate { SetLanguage(_currentLanguage == UiLanguage.VI ? UiLanguage.EN : UiLanguage.VI); },
                15,
                new Thickness(13, 7, 13, 7));
            _langToggleBtn.Margin = new Thickness(0, 0, 8, 0);
            rightControls.Children.Add(_langToggleBtn);

            _themeToggleBtn = ClayControls.CreateClayButton(
                string.Empty,
                Icons.Moon,
                ClayButtonKind.Soft,
                delegate { SetTheme(_currentTheme == ThemeMode.SakuraLight ? ThemeMode.SakuraDark : ThemeMode.SakuraLight); },
                15,
                new Thickness(13, 7, 13, 7));
            _themeToggleBtn.Margin = new Thickness(0, 0, 8, 0);
            rightControls.Children.Add(_themeToggleBtn);

            _terminalBtn = ClayControls.CreateClayButton(
                string.Empty,
                Icons.Terminal,
                ClayButtonKind.Ghost,
                delegate { OpenClassicCliWindow(); },
                15,
                new Thickness(13, 7, 13, 7));
            _terminalBtn.Margin = new Thickness(0, 0, 12, 0);
            rightControls.Children.Add(_terminalBtn);

            Button minBtn = ClayControls.CreateClayButton(
                null,
                Icons.Minimize,
                ClayButtonKind.Ghost,
                delegate { this.WindowState = WindowState.Minimized; },
                14,
                new Thickness(9));
            minBtn.Margin = new Thickness(0, 0, 6, 0);
            rightControls.Children.Add(minBtn);

            Button maxBtn = ClayControls.CreateClayButton(
                null,
                Icons.Maximize,
                ClayButtonKind.Ghost,
                delegate { ToggleMaximize(); },
                14,
                new Thickness(9));
            maxBtn.Margin = new Thickness(0, 0, 6, 0);
            rightControls.Children.Add(maxBtn);

            Button closeBtn = ClayControls.CreateClayButton(
                null,
                Icons.Close,
                ClayButtonKind.Danger,
                delegate { this.Close(); },
                14,
                new Thickness(9));
            rightControls.Children.Add(closeBtn);

            Grid.SetColumn(rightControls, 1);
            _headerBar.Children.Add(rightControls);

            Grid.SetRow(_headerBar, 0);
            parent.Children.Add(_headerBar);
        }

        private void BuildBody(Grid parent)
        {
            Grid body = new Grid();
            body.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(264) });
            body.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

            // Left Clay Navigation Rail
            Grid navGrid = new Grid();
            navGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
            navGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

            StackPanel navList = new StackPanel();
            string[][] navDefs = new string[][]
            {
                new string[] { "dashboard", Icons.Dashboard },
                new string[] { "network", Icons.Network },
                new string[] { "cleanup", Icons.Cleanup },
                new string[] { "throttle", Icons.Throttle },
                new string[] { "cs2", Icons.Cs2 },
                new string[] { "tools", Icons.Tools }
            };

            foreach (string[] def in navDefs)
            {
                string pageKey = def[0];
                string icon = def[1];
                Button navBtn = CreateNavButton(pageKey, icon);
                _navButtons[pageKey] = navBtn;
                navList.Children.Add(navBtn);
            }
            Grid.SetRow(navList, 0);
            navGrid.Children.Add(navList);

            StackPanel railFooter = new StackPanel();
            _consoleToggleBtn = ClayControls.CreateClayButton(
                string.Empty,
                Icons.Log,
                ClayButtonKind.Soft,
                delegate { ToggleConsoleDrawer(); },
                16,
                new Thickness(14, 10, 14, 10));
            _consoleToggleBtn.HorizontalContentAlignment = HorizontalAlignment.Left;
            railFooter.Children.Add(_consoleToggleBtn);
            Grid.SetRow(railFooter, 1);
            navGrid.Children.Add(railFooter);

            Border sidebarCard = ClayControls.CreateClayCard(navGrid, 24, new Thickness(14, 16, 14, 14), false, true);
            sidebarCard.SetResourceReference(Border.BackgroundProperty, "SidebarBrush");
            sidebarCard.Margin = new Thickness(0, 0, 18, 0);
            Grid.SetColumn(sidebarCard, 0);
            body.Children.Add(sidebarCard);

            // Right Scrollable Page Host
            ScrollViewer pageScroller = new ScrollViewer();
            pageScroller.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;
            pageScroller.HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled;
            pageScroller.Padding = new Thickness(2, 2, 10, 8);
            pageScroller.Resources.Add(typeof(System.Windows.Controls.Primitives.ScrollBar), BuildSakuraScrollBarStyle());

            _pageHost = new ContentControl();
            _pageHost.RenderTransform = new TranslateTransform(0, 0);
            pageScroller.Content = _pageHost;

            Grid.SetColumn(pageScroller, 1);
            body.Children.Add(pageScroller);

            Grid.SetRow(body, 1);
            parent.Children.Add(body);
        }

        private Button CreateNavButton(string pageKey, string iconPath)
        {
            Button btn = new Button();
            btn.Tag = pageKey;
            btn.Cursor = Cursors.Hand;
            btn.FocusVisualStyle = null;
            btn.Margin = new Thickness(0, 0, 0, 8);
            btn.RenderTransformOrigin = new Point(0.5, 0.5);
            ScaleTransform scale = new ScaleTransform(1.0, 1.0);
            btn.RenderTransform = scale;

            ControlTemplate tpl = new ControlTemplate(typeof(Button));
            FrameworkElementFactory bd = new FrameworkElementFactory(typeof(Border));
            bd.Name = "NavChrome";
            bd.SetValue(Border.CornerRadiusProperty, new CornerRadius(16));
            bd.SetValue(Border.PaddingProperty, new Thickness(14, 11, 14, 11));
            bd.SetValue(Border.BorderThicknessProperty, new Thickness(1.2));

            FrameworkElementFactory cp = new FrameworkElementFactory(typeof(ContentPresenter));
            bd.AppendChild(cp);
            tpl.VisualTree = bd;
            btn.Template = tpl;

            btn.Click += delegate { NavigateTo(pageKey); };
            btn.MouseEnter += delegate
            {
                AnimateButtonScale(scale, 1.02, 110);
            };
            btn.MouseLeave += delegate
            {
                AnimateButtonScale(scale, 1.0, 120);
            };

            return btn;
        }

        private void BuildConsoleDrawer(Grid parent)
        {
            StackPanel drawerInner = new StackPanel();

            Grid topRow = new Grid();
            topRow.Margin = new Thickness(0, 0, 0, 8);
            topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            _consoleTitleTb = new TextBlock();
            _consoleTitleTb.FontSize = 12.5;
            _consoleTitleTb.FontWeight = FontWeights.Bold;
            _consoleTitleTb.VerticalAlignment = VerticalAlignment.Center;
            _consoleTitleTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(_consoleTitleTb, 0);
            topRow.Children.Add(_consoleTitleTb);

            _consoleClearBtn = ClayControls.CreateClayButton(
                string.Empty,
                null,
                ClayButtonKind.Soft,
                delegate { _consoleOutputBox.Clear(); },
                12,
                new Thickness(12, 4, 12, 4));
            Grid.SetColumn(_consoleClearBtn, 1);
            topRow.Children.Add(_consoleClearBtn);
            drawerInner.Children.Add(topRow);

            Border termBoxWrap = new Border();
            termBoxWrap.CornerRadius = new CornerRadius(14);
            termBoxWrap.Padding = new Thickness(10, 8, 10, 8);
            termBoxWrap.SetResourceReference(Border.BackgroundProperty, "ConsoleBgBrush");

            _consoleScroll = new ScrollViewer();
            _consoleScroll.Height = 126;
            _consoleScroll.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;

            _consoleOutputBox = new TextBox();
            _consoleOutputBox.IsReadOnly = true;
            _consoleOutputBox.BorderThickness = new Thickness(0);
            _consoleOutputBox.Background = Brushes.Transparent;
            _consoleOutputBox.FontFamily = new FontFamily("Consolas");
            _consoleOutputBox.FontSize = 11.5;
            _consoleOutputBox.TextWrapping = TextWrapping.Wrap;
            _consoleOutputBox.SetResourceReference(TextBox.ForegroundProperty, "ConsoleFgBrush");
            _consoleScroll.Content = _consoleOutputBox;
            termBoxWrap.Child = _consoleScroll;
            drawerInner.Children.Add(termBoxWrap);

            _consoleDrawer = ClayControls.CreateClayCard(drawerInner, 20, new Thickness(14, 10, 14, 12), false, true);
            _consoleDrawer.Margin = new Thickness(0, 10, 0, 0);
            _consoleDrawer.Visibility = Visibility.Collapsed;

            Grid.SetRow(_consoleDrawer, 2);
            parent.Children.Add(_consoleDrawer);
        }

        private void BuildStatusFooter(Grid parent)
        {
            Grid footerGrid = new Grid();
            footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(220) });
            footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            _spinnerContainer = new Grid();
            _spinnerContainer.Width = 22;
            _spinnerContainer.Height = 22;
            _spinnerContainer.Margin = new Thickness(0, 0, 10, 0);
            _spinnerContainer.Visibility = Visibility.Collapsed;
            _spinnerRotate = new RotateTransform(0, 11, 11);
            _spinnerContainer.RenderTransform = _spinnerRotate;

            System.Windows.Shapes.Path spinPetal = new System.Windows.Shapes.Path();
            spinPetal.Data = Geometry.Parse(Icons.SakuraBlossom);
            spinPetal.Stretch = Stretch.Uniform;
            spinPetal.SetResourceReference(Shape.FillProperty, "AccentPrimaryBrush");
            _spinnerContainer.Children.Add(spinPetal);
            Grid.SetColumn(_spinnerContainer, 0);
            footerGrid.Children.Add(_spinnerContainer);

            _statusLabelTb = new TextBlock();
            _statusLabelTb.FontSize = 12.5;
            _statusLabelTb.FontWeight = FontWeights.SemiBold;
            _statusLabelTb.VerticalAlignment = VerticalAlignment.Center;
            _statusLabelTb.TextTrimming = TextTrimming.CharacterEllipsis;
            _statusLabelTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            Grid.SetColumn(_statusLabelTb, 1);
            footerGrid.Children.Add(_statusLabelTb);

            _progressTrack = new Border();
            _progressTrack.Height = 10;
            _progressTrack.CornerRadius = new CornerRadius(5);
            _progressTrack.Margin = new Thickness(12, 0, 12, 0);
            _progressTrack.VerticalAlignment = VerticalAlignment.Center;
            _progressTrack.ClipToBounds = true;
            _progressTrack.SetResourceReference(Border.BackgroundProperty, "TrackBgBrush");

            _progressBarFill = new Border();
            _progressBarFill.Height = 10;
            _progressBarFill.CornerRadius = new CornerRadius(5);
            _progressBarFill.HorizontalAlignment = HorizontalAlignment.Left;
            _progressBarFill.Width = 0;
            _progressBarFill.SetResourceReference(Border.BackgroundProperty, "AccentPrimaryBrush");
            _progressTrack.Child = _progressBarFill;
            _progressTrack.SizeChanged += delegate { UpdateProgressBarWidth(); };
            Grid.SetColumn(_progressTrack, 2);
            footerGrid.Children.Add(_progressTrack);

            _elapsedTb = new TextBlock();
            _elapsedTb.FontSize = 12;
            _elapsedTb.FontFamily = new FontFamily("Consolas");
            _elapsedTb.VerticalAlignment = VerticalAlignment.Center;
            _elapsedTb.Margin = new Thickness(0, 0, 10, 0);
            _elapsedTb.SetResourceReference(TextBlock.ForegroundProperty, "TextMutedBrush");
            Grid.SetColumn(_elapsedTb, 3);
            footerGrid.Children.Add(_elapsedTb);

            _cancelTaskBtn = ClayControls.CreateClayButton(
                string.Empty,
                Icons.Close,
                ClayButtonKind.Danger,
                delegate
                {
                    if (_activeCts != null)
                    {
                        _activeCts.Cancel();
                    }
                },
                12,
                new Thickness(10, 4, 10, 4));
            _cancelTaskBtn.Visibility = Visibility.Collapsed;
            Grid.SetColumn(_cancelTaskBtn, 4);
            footerGrid.Children.Add(_cancelTaskBtn);

            Border footerCard = ClayControls.CreateClayCard(footerGrid, 18, new Thickness(16, 10, 16, 10), false, false);
            footerCard.Margin = new Thickness(0, 12, 0, 0);
            Grid.SetRow(footerCard, 3);
            parent.Children.Add(footerCard);

            _activityWatch = new Stopwatch();
            _activityTimer = new DispatcherTimer();
            _activityTimer.Interval = TimeSpan.FromMilliseconds(45);
            _activityTimer.Tick += delegate
            {
                _spinnerRotate.Angle = (_spinnerRotate.Angle + 9) % 360;
                _elapsedTb.Text = string.Format("{0:0.0}s", _activityWatch.Elapsed.TotalSeconds);
            };
        }

        private void UpdateChromeTextAndThemeIndicators()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            _headerTitleTb.Text = s.AppTitle;
            _headerSubTb.Text = s.AppSubtitle;

            bool isAdmin = BridgeClient.IsAdministrator();
            _adminPill.SetResourceReference(Border.BackgroundProperty, isAdmin ? "StatusOkBgBrush" : "StatusWarnBgBrush");
            _adminPillText.SetResourceReference(TextBlock.ForegroundProperty, isAdmin ? "StatusOkFgBrush" : "StatusWarnFgBrush");
            _adminPillText.Text = isAdmin ? s.AdminBadge : s.StandardBadge;
            _elevateHeaderBtn.Visibility = isAdmin ? Visibility.Collapsed : Visibility.Visible;
            SetButtonContent(_elevateHeaderBtn, s.ElevateBtn, Icons.Shield, "AccentTextBrush");

            SetButtonContent(_langToggleBtn, _currentLanguage == UiLanguage.VI ? "VI -> EN" : "EN -> VI", null, "AccentSoftTextBrush");

            bool isDark = _currentTheme == ThemeMode.SakuraDark;
            SetButtonContent(
                _themeToggleBtn,
                isDark ? s.ModeDarkLabel : s.ModeLightLabel,
                isDark ? Icons.Moon : Icons.Sun,
                "AccentSoftTextBrush");

            SetButtonContent(_terminalBtn, s.OpenTerminalBtn, Icons.Terminal, "TextPrimaryBrush");
            SetButtonContent(_consoleToggleBtn, _consoleVisible ? s.ConsoleHideBtn : s.ConsoleToggleBtn, Icons.Log, "AccentSoftTextBrush");
            _consoleTitleTb.Text = s.ConsoleTitle;
            SetButtonContent(_consoleClearBtn, s.ConsoleClear, null, "AccentSoftTextBrush");
            SetButtonContent(_cancelTaskBtn, s.CancelBtn, Icons.Close, "DangerTextBrush");

            if (!_isBusy)
            {
                _statusLabelTb.Text = s.ReadyStatus;
            }
            UpdateNavStyles();
        }

        private void SetButtonContent(Button btn, string text, string iconPath, string fgKey)
        {
            if (btn == null)
            {
                return;
            }
            StackPanel panel = new StackPanel();
            panel.Orientation = Orientation.Horizontal;
            panel.VerticalAlignment = VerticalAlignment.Center;
            if (!string.IsNullOrEmpty(iconPath))
            {
                FrameworkElement icon = ClayControls.MakeIcon(iconPath, 14, fgKey) as FrameworkElement;
                if (icon != null)
                {
                    if (!string.IsNullOrEmpty(text))
                    {
                        icon.Margin = new Thickness(0, 0, 8, 0);
                    }
                    icon.VerticalAlignment = VerticalAlignment.Center;
                    panel.Children.Add(icon);
                }
            }
            if (!string.IsNullOrEmpty(text))
            {
                TextBlock tb = new TextBlock();
                tb.Text = text;
                tb.FontSize = 12.5;
                tb.FontWeight = FontWeights.SemiBold;
                tb.VerticalAlignment = VerticalAlignment.Center;
                tb.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
                panel.Children.Add(tb);
            }
            btn.Content = panel;
        }

        private void UpdateNavStyles()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            Dictionary<string, string> labels = new Dictionary<string, string>();
            labels["dashboard"] = s.NavDashboard;
            labels["network"] = s.NavNetwork;
            labels["cleanup"] = s.NavCleanup;
            labels["throttle"] = s.NavThrottle;
            labels["cs2"] = s.NavCs2;
            labels["tools"] = s.NavTools;

            Dictionary<string, string> icons = new Dictionary<string, string>();
            icons["dashboard"] = Icons.Dashboard;
            icons["network"] = Icons.Network;
            icons["cleanup"] = Icons.Cleanup;
            icons["throttle"] = Icons.Throttle;
            icons["cs2"] = Icons.Cs2;
            icons["tools"] = Icons.Tools;

            foreach (KeyValuePair<string, Button> kvp in _navButtons)
            {
                string key = kvp.Key;
                Button btn = kvp.Value;
                bool active = string.Equals(key, _currentPage, StringComparison.OrdinalIgnoreCase);

                btn.ApplyTemplate();
                Border chrome = btn.Template.FindName("NavChrome", btn) as Border;
                if (chrome != null)
                {
                    if (active)
                    {
                        chrome.SetResourceReference(Border.BackgroundProperty, "NavActiveBrush");
                        chrome.SetResourceReference(Border.BorderBrushProperty, "CardInnerSheenBrush");
                        DropShadowEffect navGlow = new DropShadowEffect();
                        navGlow.BlurRadius = 16;
                        navGlow.ShadowDepth = 4;
                        navGlow.Direction = 305;
                        navGlow.Color = ThemePalette.GetPalette(_currentTheme).ButtonShadow;
                        navGlow.Opacity = ThemePalette.GetPalette(_currentTheme).ButtonShadowOpacity;
                        chrome.Effect = navGlow;
                    }
                    else
                    {
                        chrome.Background = Brushes.Transparent;
                        chrome.BorderBrush = Brushes.Transparent;
                        chrome.Effect = null;
                    }
                }

                string fgKey = active ? "NavActiveTextBrush" : "TextSecondaryBrush";
                StackPanel row = new StackPanel();
                row.Orientation = Orientation.Horizontal;
                row.VerticalAlignment = VerticalAlignment.Center;

                FrameworkElement ic = ClayControls.MakeIcon(icons[key], 16, fgKey) as FrameworkElement;
                if (ic != null)
                {
                    ic.Margin = new Thickness(0, 0, 12, 0);
                    ic.VerticalAlignment = VerticalAlignment.Center;
                    row.Children.Add(ic);
                }

                TextBlock tb = new TextBlock();
                tb.Text = labels[key];
                tb.FontSize = 13;
                tb.FontWeight = active ? FontWeights.Bold : FontWeights.SemiBold;
                tb.VerticalAlignment = VerticalAlignment.Center;
                tb.TextTrimming = TextTrimming.CharacterEllipsis;
                tb.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
                row.Children.Add(tb);

                btn.Content = row;
            }
        }

        private void RenderCurrentPage(bool animate)
        {
            UIElement pageContent;
            if (_currentPage == "network")
            {
                pageContent = BuildNetworkPage();
            }
            else if (_currentPage == "cleanup")
            {
                pageContent = BuildCleanupPage();
            }
            else if (_currentPage == "throttle")
            {
                pageContent = BuildThrottlePage();
            }
            else if (_currentPage == "cs2")
            {
                pageContent = BuildCs2Page();
            }
            else if (_currentPage == "tools")
            {
                pageContent = BuildToolsPage();
            }
            else
            {
                pageContent = BuildDashboardPage();
            }

            _pageHost.Content = pageContent;
            _pageHost.BeginAnimation(UIElement.OpacityProperty, null);
            _pageHost.Opacity = 1.0;

            TranslateTransform tt = _pageHost.RenderTransform as TranslateTransform;
            if (tt != null)
            {
                tt.BeginAnimation(TranslateTransform.XProperty, null);
                tt.X = 0;
            }

            if (animate && this.IsVisible)
            {
                if (tt != null)
                {
                    DoubleAnimation slide = new DoubleAnimation(10, 0, TimeSpan.FromMilliseconds(160));
                    CubicEase ease = new CubicEase();
                    ease.EasingMode = EasingMode.EaseOut;
                    slide.EasingFunction = ease;
                    tt.BeginAnimation(TranslateTransform.XProperty, slide);
                }
                DoubleAnimation fade = new DoubleAnimation(0.75, 1.0, TimeSpan.FromMilliseconds(160));
                _pageHost.BeginAnimation(UIElement.OpacityProperty, fade);
            }
        }

        private Style BuildSakuraScrollBarStyle()
        {
            const string xaml =
                "<Style xmlns=\"http://schemas.microsoft.com/winfx/2006/xaml/presentation\" TargetType=\"{x:Type ScrollBar}\" xmlns:x=\"http://schemas.microsoft.com/winfx/2006/xaml\">" +
                "<Setter Property=\"Width\" Value=\"7\"/>" +
                "<Setter Property=\"MinWidth\" Value=\"7\"/>" +
                "<Setter Property=\"Background\" Value=\"Transparent\"/>" +
                "<Setter Property=\"Template\">" +
                "<Setter.Value>" +
                "<ControlTemplate TargetType=\"{x:Type ScrollBar}\">" +
                "<Track x:Name=\"PART_Track\" IsDirectionReversed=\"True\">" +
                "<Track.Thumb>" +
                "<Thumb>" +
                "<Thumb.Template>" +
                "<ControlTemplate TargetType=\"{x:Type Thumb}\">" +
                "<Border CornerRadius=\"3.5\" Background=\"{DynamicResource AccentSoftBrush}\"/>" +
                "</ControlTemplate>" +
                "</Thumb.Template>" +
                "</Thumb>" +
                "</Track.Thumb>" +
                "</Track>" +
                "</ControlTemplate>" +
                "</Setter.Value>" +
                "</Setter>" +
                "</Style>";
            return (Style)System.Windows.Markup.XamlReader.Parse(xaml);
        }

        // ==================== PAGE 1: DASHBOARD ====================
        private UIElement BuildDashboardPage()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();

            // Hero Welcome Clay Card
            Grid heroGrid = new Grid();
            heroGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            heroGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            heroGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            Border mascotFrame = new Border();
            mascotFrame.Width = 76;
            mascotFrame.Height = 76;
            mascotFrame.CornerRadius = new CornerRadius(24);
            mascotFrame.Margin = new Thickness(0, 0, 18, 0);
            mascotFrame.SetResourceReference(Border.BackgroundProperty, "CardSurfaceBrush");
            mascotFrame.SetResourceReference(Border.BorderBrushProperty, "CardBorderBrush");
            mascotFrame.BorderThickness = new Thickness(2);
            mascotFrame.ClipToBounds = true;
            if (_mascotBitmap != null)
            {
                Image img = new Image();
                img.Source = _mascotBitmap;
                img.Stretch = Stretch.UniformToFill;
                RenderOptions.SetBitmapScalingMode(img, BitmapScalingMode.HighQuality);
                mascotFrame.Child = img;
            }
            Grid.SetColumn(mascotFrame, 0);
            heroGrid.Children.Add(mascotFrame);

            StackPanel heroText = new StackPanel();
            heroText.VerticalAlignment = VerticalAlignment.Center;
            TextBlock hTitle = new TextBlock();
            hTitle.Text = s.DashHeroTitle;
            hTitle.FontSize = 22;
            hTitle.FontWeight = FontWeights.Bold;
            hTitle.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            heroText.Children.Add(hTitle);

            TextBlock hSub = new TextBlock();
            hSub.Text = s.DashHeroSub;
            hSub.FontSize = 13;
            hSub.TextWrapping = TextWrapping.Wrap;
            hSub.Margin = new Thickness(0, 4, 0, 0);
            hSub.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            heroText.Children.Add(hSub);
            Grid.SetColumn(heroText, 1);
            heroGrid.Children.Add(heroText);

            Button refreshBtn = ClayControls.CreateClayButton(
                s.DashRefresh,
                Icons.Refresh,
                ClayButtonKind.Primary,
                delegate { RefreshInitialData(); },
                16,
                new Thickness(16, 10, 16, 10));
            refreshBtn.VerticalAlignment = VerticalAlignment.Center;
            refreshBtn.Margin = new Thickness(14, 0, 0, 0);
            Grid.SetColumn(refreshBtn, 2);
            heroGrid.Children.Add(refreshBtn);

            Border heroCard = ClayControls.CreateClayCard(heroGrid, 26, new Thickness(22, 20, 22, 20), true, true);
            heroCard.Margin = new Thickness(0, 0, 0, 16);
            stack.Children.Add(heroCard);

            // 2x2 Telemetry Metric Cards
            string adapterVal = BridgeClient.GetString(_dashboardData, "AdapterName");
            string adapterState = BridgeClient.GetString(_dashboardData, "AdapterStatus");
            string dnsVal = BridgeClient.GetString(_dashboardData, "DnsText");
            string taskVal = BridgeClient.GetString(_dashboardData, "TaskStatus");
            string winVal = BridgeClient.GetString(_dashboardData, "WindowsVersion");
            string psVal = BridgeClient.GetString(_dashboardData, "PowerShellVersion");

            Grid metricsGrid = new Grid();
            metricsGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            metricsGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(14) });
            metricsGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            metricsGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            metricsGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(14) });
            metricsGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

            Border m1 = CreateMetricCard(
                s.DashAdapter,
                string.IsNullOrEmpty(adapterVal) ? "---" : adapterVal,
                string.IsNullOrEmpty(adapterState) ? "..." : adapterState,
                string.Equals(adapterState, "Up", StringComparison.OrdinalIgnoreCase) ? "StatusOkBgBrush" : "StatusWarnBgBrush",
                string.Equals(adapterState, "Up", StringComparison.OrdinalIgnoreCase) ? "StatusOkFgBrush" : "StatusWarnFgBrush");
            Grid.SetRow(m1, 0); Grid.SetColumn(m1, 0);
            metricsGrid.Children.Add(m1);

            Border m2 = CreateMetricCard(
                s.DashDns,
                string.IsNullOrEmpty(dnsVal) ? "---" : dnsVal,
                string.IsNullOrEmpty(BridgeClient.GetString(_dashboardData, "Ipv4Source"))
                    ? "IPv4"
                    : ("IPv4: " + BridgeClient.GetString(_dashboardData, "Ipv4Source")),
                "StatusInfoBgBrush",
                "StatusInfoFgBrush");
            Grid.SetRow(m2, 0); Grid.SetColumn(m2, 2);
            metricsGrid.Children.Add(m2);

            bool taskReady = !string.IsNullOrEmpty(taskVal) && !string.Equals(taskVal, "Not installed", StringComparison.OrdinalIgnoreCase);
            Border m3 = CreateMetricCard(
                s.DashTask,
                string.IsNullOrEmpty(taskVal) ? "---" : taskVal,
                "NetBoost Auto DNS Optimizer",
                taskReady ? "StatusOkBgBrush" : "AccentSoftBrush",
                taskReady ? "StatusOkFgBrush" : "AccentSoftTextBrush");
            Grid.SetRow(m3, 2); Grid.SetColumn(m3, 0);
            metricsGrid.Children.Add(m3);

            Border m4 = CreateMetricCard(
                s.DashRuntime,
                string.IsNullOrEmpty(winVal) ? Environment.OSVersion.Version.ToString() : ("Windows " + winVal),
                string.IsNullOrEmpty(psVal) ? "PowerShell 5.1" : ("PowerShell " + psVal),
                "AccentSoftBrush",
                "AccentSoftTextBrush");
            Grid.SetRow(m4, 2); Grid.SetColumn(m4, 2);
            metricsGrid.Children.Add(m4);

            metricsGrid.Margin = new Thickness(0, 0, 0, 18);
            stack.Children.Add(metricsGrid);

            // Quick Actions Section
            TextBlock qHeader = MakeSectionTitle(s.DashQuickTitle);
            stack.Children.Add(qHeader);

            Grid quickGrid = new Grid();
            quickGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            quickGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(14) });
            quickGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            quickGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            quickGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(14) });
            quickGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

            Border q1 = CreateQuickActionCard(s.QuickAutoDnsTitle, s.QuickAutoDnsSub, Icons.Network, ClayButtonKind.Primary, delegate
            {
                NavigateTo("network");
                RunDnsAutoAction();
            });
            Grid.SetRow(q1, 0); Grid.SetColumn(q1, 0);
            quickGrid.Children.Add(q1);

            Border q2 = CreateQuickActionCard(s.QuickCleanTitle, s.QuickCleanSub, Icons.Cleanup, ClayButtonKind.Soft, delegate
            {
                NavigateTo("cleanup");
                RunCleanupAction("4", false, s.QuickCleanTitle, "none");
            });
            Grid.SetRow(q2, 0); Grid.SetColumn(q2, 2);
            quickGrid.Children.Add(q2);

            Border q3 = CreateQuickActionCard(s.QuickThrottleTitle, s.QuickThrottleSub, Icons.Throttle, ClayButtonKind.Soft, delegate
            {
                NavigateTo("throttle");
                LoadThrottleStatus();
            });
            Grid.SetRow(q3, 2); Grid.SetColumn(q3, 0);
            quickGrid.Children.Add(q3);

            Border q4 = CreateQuickActionCard(s.QuickCs2Title, s.QuickCs2Sub, Icons.Cs2, ClayButtonKind.Soft, delegate
            {
                NavigateTo("cs2");
                LoadCs2Status();
            });
            Grid.SetRow(q4, 2); Grid.SetColumn(q4, 2);
            quickGrid.Children.Add(q4);

            stack.Children.Add(quickGrid);
            return stack;
        }

        // ==================== PAGE 2: NETWORK & DNS ====================
        private UIElement BuildNetworkPage()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();
            stack.Children.Add(MakePageHeader(s.NetTitle, s.NetSub));

            // Benchmark Card
            StackPanel probeStack = new StackPanel();
            Grid probeTop = new Grid();
            probeTop.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            probeTop.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            TextBlock probeTitle = new TextBlock();
            probeTitle.Text = s.NetProbeCardTitle;
            probeTitle.FontSize = 15.5;
            probeTitle.FontWeight = FontWeights.Bold;
            probeTitle.VerticalAlignment = VerticalAlignment.Center;
            probeTitle.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(probeTitle, 0);
            probeTop.Children.Add(probeTitle);

            Button autoBtn = ClayControls.CreateClayButton(
                s.NetAutoBtn,
                Icons.Play,
                ClayButtonKind.Primary,
                delegate { RunDnsAutoAction(); },
                15,
                new Thickness(16, 9, 16, 9));
            Grid.SetColumn(autoBtn, 1);
            probeTop.Children.Add(autoBtn);
            probeStack.Children.Add(probeTop);

            if (_dnsProbeData == null)
            {
                TextBlock emptyProbe = new TextBlock();
                emptyProbe.Text = s.NetAwaitingProbe;
                emptyProbe.FontSize = 13;
                emptyProbe.Margin = new Thickness(0, 12, 0, 12);
                emptyProbe.TextWrapping = TextWrapping.Wrap;
                emptyProbe.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                probeStack.Children.Add(emptyProbe);
            }
            else
            {
                double gAvg = BridgeClient.GetDouble(_dnsProbeData, "GoogleAvgMs");
                double cfAvg = BridgeClient.GetDouble(_dnsProbeData, "CloudflareAvgMs");
                double maxMs = Math.Max(20.0, Math.Max(gAvg, cfAvg) * 1.15);

                probeStack.Children.Add(BuildPingComparisonRow(s.NetGoogleLabel, gAvg, BridgeClient.GetDouble(_dnsProbeData, "GoogleMinMs"), BridgeClient.GetInt(_dnsProbeData, "GoogleLoss"), maxMs, gAvg > 0 && (cfAvg < 0 || gAvg <= cfAvg)));
                probeStack.Children.Add(BuildPingComparisonRow(s.NetCloudflareLabel, cfAvg, BridgeClient.GetDouble(_dnsProbeData, "CloudflareMinMs"), BridgeClient.GetInt(_dnsProbeData, "CloudflareLoss"), maxMs, cfAvg > 0 && (gAvg < 0 || cfAvg <= gAvg)));

                string winnerMsg = BridgeClient.GetString(_dnsProbeData, "Message");
                if (!string.IsNullOrEmpty(winnerMsg))
                {
                    Border winPill = ClayControls.CreateBadge(winnerMsg, "StatusOkBgBrush", "StatusOkFgBrush");
                    winPill.HorizontalAlignment = HorizontalAlignment.Left;
                    winPill.Margin = new Thickness(0, 8, 0, 0);
                    probeStack.Children.Add(winPill);
                }
            }

            WrapPanel providerButtons = new WrapPanel();
            providerButtons.Margin = new Thickness(0, 16, 0, 0);
            providerButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.NetGoogleBtn, Icons.Network, ClayButtonKind.Soft, delegate { RunSimpleDnsAction("dns-google"); }, 14, new Thickness(14, 9, 14, 9))));
            providerButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.NetCloudflareBtn, Icons.Network, ClayButtonKind.Soft, delegate { RunSimpleDnsAction("dns-cloudflare"); }, 14, new Thickness(14, 9, 14, 9))));
            providerButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.NetResetBtn, Icons.Restore, ClayButtonKind.Ghost, delegate { RunSimpleDnsAction("dns-reset"); }, 14, new Thickness(14, 9, 14, 9))));
            providerButtons.Children.Add(ClayControls.CreateClayButton(s.NetFlushBtn, Icons.Cleanup, ClayButtonKind.Ghost, delegate { RunSimpleDnsAction("dns-flush"); }, 14, new Thickness(14, 9, 14, 9)));
            probeStack.Children.Add(providerButtons);

            Border probeCard = ClayControls.CreateClayCard(probeStack, 24, new Thickness(20), false, true);
            probeCard.Margin = new Thickness(0, 0, 0, 16);
            stack.Children.Add(probeCard);

            // Scheduled Task & Status Card
            StackPanel taskStack = new StackPanel();
            TextBlock taskTitle = new TextBlock();
            taskTitle.Text = s.NetTaskCardTitle;
            taskTitle.FontSize = 15.5;
            taskTitle.FontWeight = FontWeights.Bold;
            taskTitle.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            taskStack.Children.Add(taskTitle);

            string taskStatus = BridgeClient.GetString(_dashboardData, "TaskStatus");
            string currentDns = BridgeClient.GetString(_dashboardData, "DnsText");
            string adapter = BridgeClient.GetString(_dashboardData, "AdapterName");

            TextBlock currentInfo = new TextBlock();
            currentInfo.Text = string.Format("{0}: {1}  |  {2}: {3}  |  {4}: {5}",
                s.DashAdapter, string.IsNullOrEmpty(adapter) ? "---" : adapter,
                s.DashDns, string.IsNullOrEmpty(currentDns) ? "---" : currentDns,
                s.DashTask, string.IsNullOrEmpty(taskStatus) ? "---" : taskStatus);
            currentInfo.FontSize = 12.5;
            currentInfo.TextWrapping = TextWrapping.Wrap;
            currentInfo.Margin = new Thickness(0, 6, 0, 14);
            currentInfo.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            taskStack.Children.Add(currentInfo);

            WrapPanel taskBtns = new WrapPanel();
            taskBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.NetTaskCreateBtn, Icons.Check, ClayButtonKind.Primary, delegate { RunSimpleDnsAction("task-install"); }, 14, new Thickness(14, 9, 14, 9))));
            taskBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.NetTaskRemoveBtn, Icons.Close, ClayButtonKind.Soft, delegate { RunSimpleDnsAction("task-remove"); }, 14, new Thickness(14, 9, 14, 9))));
            taskBtns.Children.Add(ClayControls.CreateClayButton(s.DashRefresh, Icons.Refresh, ClayButtonKind.Ghost, delegate { RefreshDashboard(); }, 14, new Thickness(14, 9, 14, 9)));
            taskStack.Children.Add(taskBtns);

            stack.Children.Add(ClayControls.CreateClayCard(taskStack, 24, new Thickness(20), false, true));
            return stack;
        }

        private UIElement BuildPingComparisonRow(string label, double avgMs, double minMs, int lossPct, double maxMs, bool isWinner)
        {
            StackPanel row = new StackPanel();
            row.Margin = new Thickness(0, 12, 0, 4);

            Grid top = new Grid();
            top.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            top.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            TextBlock nameTb = new TextBlock();
            nameTb.Text = label;
            nameTb.FontSize = 13;
            nameTb.FontWeight = FontWeights.SemiBold;
            nameTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(nameTb, 0);
            top.Children.Add(nameTb);

            TextBlock valTb = new TextBlock();
            valTb.Text = avgMs >= 0
                ? string.Format("avg {0:0.0} ms | min {1:0.0} ms | loss {2}%", avgMs, minMs, lossPct)
                : "timeout";
            valTb.FontSize = 12.5;
            valTb.FontFamily = new FontFamily("Consolas");
            valTb.FontWeight = isWinner ? FontWeights.Bold : FontWeights.Normal;
            valTb.SetResourceReference(TextBlock.ForegroundProperty, isWinner ? "StatusOkFgBrush" : "TextSecondaryBrush");
            Grid.SetColumn(valTb, 1);
            top.Children.Add(valTb);
            row.Children.Add(top);

            Border track = new Border();
            track.Height = 12;
            track.CornerRadius = new CornerRadius(6);
            track.Margin = new Thickness(0, 6, 0, 0);
            track.ClipToBounds = true;
            track.SetResourceReference(Border.BackgroundProperty, "TrackBgBrush");

            double ratio = avgMs > 0 ? Math.Min(1.0, Math.Max(0.08, avgMs / maxMs)) : 0.0;
            Grid barGrid = new Grid();
            barGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(ratio, GridUnitType.Star) });
            barGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(Math.Max(0.001, 1.0 - ratio), GridUnitType.Star) });

            Border fill = new Border();
            fill.Height = 12;
            fill.CornerRadius = new CornerRadius(6);
            fill.SetResourceReference(Border.BackgroundProperty, isWinner ? "AccentPrimaryBrush" : "AccentSoftBrush");
            Grid.SetColumn(fill, 0);
            barGrid.Children.Add(fill);
            track.Child = barGrid;
            row.Children.Add(track);
            return row;
        }

        // ==================== PAGE 3: CLEANUP CENTER ====================
        private UIElement BuildCleanupPage()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();
            stack.Children.Add(MakePageHeader(s.CleanTitle, s.CleanSub));

            // Top Options Bar
            Grid optGrid = new Grid();
            optGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            optGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            CheckBox detailToggle = new CheckBox();
            detailToggle.IsChecked = _detailedCleanupLogs;
            detailToggle.VerticalAlignment = VerticalAlignment.Center;
            TextBlock cbLabel = new TextBlock();
            cbLabel.Text = s.CleanDetailedToggle;
            cbLabel.FontSize = 13;
            cbLabel.FontWeight = FontWeights.SemiBold;
            cbLabel.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            detailToggle.Content = cbLabel;
            detailToggle.Checked += delegate { _detailedCleanupLogs = true; GuiSettingsStore.Save(_currentTheme, _currentLanguage, true); LoadCleanupCatalog(); };
            detailToggle.Unchecked += delegate { _detailedCleanupLogs = false; GuiSettingsStore.Save(_currentTheme, _currentLanguage, false); LoadCleanupCatalog(); };
            Grid.SetColumn(detailToggle, 0);
            optGrid.Children.Add(detailToggle);

            Button reloadCat = ClayControls.CreateClayButton(s.DashRefresh, Icons.Refresh, ClayButtonKind.Soft, delegate { LoadCleanupCatalog(); }, 14, new Thickness(14, 7, 14, 7));
            Grid.SetColumn(reloadCat, 1);
            optGrid.Children.Add(reloadCat);

            Border topBar = ClayControls.CreateClayCard(optGrid, 20, new Thickness(18, 12, 18, 12), false, true);
            topBar.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(topBar);

            if (_lastCleanupResult != null)
            {
                StackPanel sumStack = new StackPanel();
                TextBlock st = new TextBlock();
                st.Text = s.CleanLastRunTitle + ": " + BridgeClient.GetString(_lastCleanupResult, "Label");
                st.FontSize = 14;
                st.FontWeight = FontWeights.Bold;
                st.SetResourceReference(TextBlock.ForegroundProperty, "StatusOkFgBrush");
                sumStack.Children.Add(st);

                TextBlock sm = new TextBlock();
                sm.Text = string.Format(
                    s.CleanMetricsFmt,
                    BridgeClient.GetInt(_lastCleanupResult, "FilesChecked"),
                    BridgeClient.GetInt(_lastCleanupResult, "DirsChecked"),
                    BridgeClient.GetInt(_lastCleanupResult, "FilesDeleted"),
                    BridgeClient.GetInt(_lastCleanupResult, "DirsDeleted"),
                    BridgeClient.GetInt(_lastCleanupResult, "FilesPreserved"),
                    BridgeClient.GetInt(_lastCleanupResult, "FilesFailed") + BridgeClient.GetInt(_lastCleanupResult, "DirsFailed"),
                    BridgeClient.GetDouble(_lastCleanupResult, "ElapsedSeconds"));
                sm.FontSize = 12.5;
                sm.Margin = new Thickness(0, 4, 0, 0);
                sm.TextWrapping = TextWrapping.Wrap;
                sm.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
                sumStack.Children.Add(sm);

                Border sumCard = ClayControls.CreateClayCard(sumStack, 20, new Thickness(18, 14, 18, 14), true, true);
                sumCard.Margin = new Thickness(0, 0, 0, 16);
                stack.Children.Add(sumCard);
            }

            object[] catalogActions = BridgeClient.GetArray(_cleanupCatalogData, "Actions");
            if (catalogActions.Length == 0)
            {
                Button loadBtn = ClayControls.CreateClayButton(s.DashRefresh, Icons.Refresh, ClayButtonKind.Primary, delegate { LoadCleanupCatalog(); }, 15, new Thickness(16, 10, 16, 10));
                loadBtn.HorizontalAlignment = HorizontalAlignment.Left;
                stack.Children.Add(loadBtn);
                return stack;
            }

            AddCleanupTierSection(stack, s.CleanSafeHeader, "safe", catalogActions, s);
            AddCleanupTierSection(stack, s.CleanConfirmHeader, "confirmed", catalogActions, s);
            AddCleanupTierSection(stack, s.CleanAdvancedHeader, "advanced", catalogActions, s);
            return stack;
        }

        private void AddCleanupTierSection(StackPanel parent, string heading, string sectionKey, object[] actions, UiStrings s)
        {
            List<Dictionary<string, object>> matching = new List<Dictionary<string, object>>();
            foreach (object obj in actions)
            {
                Dictionary<string, object> dict = obj as Dictionary<string, object>;
                if (dict != null && string.Equals(BridgeClient.GetString(dict, "Section"), sectionKey, StringComparison.OrdinalIgnoreCase))
                {
                    matching.Add(dict);
                }
            }
            if (matching.Count == 0)
            {
                return;
            }

            parent.Children.Add(MakeSectionTitle(heading));
            foreach (Dictionary<string, object> act in matching)
            {
                string key = BridgeClient.GetString(act, "Key");
                string label = BridgeClient.GetString(act, "Label");
                string desc = BridgeClient.GetString(act, "Description");
                string conf = BridgeClient.GetString(act, "Confirmation");
                string risk = BridgeClient.GetString(act, "Risk");
                string retention = BridgeClient.GetString(act, "Retention");
                bool isDeep = BridgeClient.GetBool(act, "Deep");

                Grid row = new Grid();
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                StackPanel info = new StackPanel();
                StackPanel topLine = new StackPanel();
                topLine.Orientation = Orientation.Horizontal;

                Border numPill = ClayControls.CreateBadge("#" + key, "AccentSoftBrush", "AccentSoftTextBrush");
                numPill.Margin = new Thickness(0, 0, 8, 0);
                topLine.Children.Add(numPill);

                TextBlock tLabel = new TextBlock();
                tLabel.Text = label;
                tLabel.FontSize = 14;
                tLabel.FontWeight = FontWeights.Bold;
                tLabel.VerticalAlignment = VerticalAlignment.Center;
                tLabel.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
                topLine.Children.Add(tLabel);

                string rBg = sectionKey == "safe" ? "StatusOkBgBrush" : (sectionKey == "confirmed" ? "StatusWarnBgBrush" : "StatusErrBgBrush");
                string rFg = sectionKey == "safe" ? "StatusOkFgBrush" : (sectionKey == "confirmed" ? "StatusWarnFgBrush" : "StatusErrFgBrush");
                Border riskPill = ClayControls.CreateBadge(risk, rBg, rFg);
                riskPill.Margin = new Thickness(10, 0, 0, 0);
                topLine.Children.Add(riskPill);

                info.Children.Add(topLine);

                TextBlock descTb = new TextBlock();
                descTb.Text = desc + " (" + retention + ")";
                descTb.FontSize = 12.5;
                descTb.TextWrapping = TextWrapping.Wrap;
                descTb.Margin = new Thickness(0, 6, 16, 0);
                descTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                info.Children.Add(descTb);

                Grid.SetColumn(info, 0);
                row.Children.Add(info);

                ClayButtonKind btnKind = sectionKey == "advanced" ? ClayButtonKind.Danger : (sectionKey == "confirmed" ? ClayButtonKind.Primary : ClayButtonKind.Soft);
                Button runBtn = ClayControls.CreateClayButton(s.CleanRunBtn, Icons.Play, btnKind, delegate
                {
                    string confirmBody = desc + "\n\n" + risk + " — " + retention;
                    if (conf == "y")
                    {
                        if (!ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, label, confirmBody, s.CleanRunBtn, null, true))
                        {
                            return;
                        }
                        RunCleanupAction(key, true, label, conf);
                    }
                    else if (conf == "CONFIRM")
                    {
                        if (!ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, label, confirmBody, s.CleanRunBtn, "CONFIRM", true))
                        {
                            return;
                        }
                        RunCleanupAction(key, true, label, conf);
                    }
                    else
                    {
                        RunCleanupAction(key, false, label, "none");
                    }
                }, 14, new Thickness(14, 9, 14, 9));
                runBtn.VerticalAlignment = VerticalAlignment.Center;
                Grid.SetColumn(runBtn, 1);
                row.Children.Add(runBtn);

                Border card = ClayControls.CreateClayCard(row, 20, new Thickness(18, 14, 18, 14), false, true);
                card.Margin = new Thickness(0, 0, 0, 10);
                parent.Children.Add(card);
            }
        }

        // ==================== PAGE 4: NETWORK THROTTLE ====================
        private UIElement BuildThrottlePage()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();
            stack.Children.Add(MakePageHeader(s.ThrTitle, s.ThrSub));

            int total = BridgeClient.GetInt(_throttleData, "TotalCount");
            int optimal = BridgeClient.GetInt(_throttleData, "OptimalCount");
            int issues = BridgeClient.GetInt(_throttleData, "IssueCount");
            bool hasBackup = BridgeClient.GetBool(_throttleData, "HasBackup");
            bool backupRestored = BridgeClient.GetBool(_throttleData, "BackupRestored");
            string summary = BridgeClient.GetString(_throttleData, "SummaryText");

            StackPanel topCardInner = new StackPanel();
            Grid topRow = new Grid();
            topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            StackPanel healthLeft = new StackPanel();
            TextBlock healthTitle = new TextBlock();
            healthTitle.Text = string.Format("{0}: {1} / {2}", s.ThrHealthLabel, optimal, total > 0 ? total : 7);
            healthTitle.FontSize = 16;
            healthTitle.FontWeight = FontWeights.Bold;
            healthTitle.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            healthLeft.Children.Add(healthTitle);

            TextBlock healthSub = new TextBlock();
            healthSub.Text = string.IsNullOrEmpty(summary) ? "..." : summary;
            healthSub.FontSize = 12.5;
            healthSub.Margin = new Thickness(0, 4, 0, 0);
            healthSub.TextWrapping = TextWrapping.Wrap;
            healthSub.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            healthLeft.Children.Add(healthSub);
            Grid.SetColumn(healthLeft, 0);
            topRow.Children.Add(healthLeft);

            string backupLabel = !hasBackup ? s.ThrBackupMissing : (backupRestored ? s.ThrBackupRestored : s.ThrBackupPresent);
            Border bBadge = ClayControls.CreateBadge(
                backupLabel,
                hasBackup && !backupRestored ? "StatusOkBgBrush" : "AccentSoftBrush",
                hasBackup && !backupRestored ? "StatusOkFgBrush" : "AccentSoftTextBrush");
            Grid.SetColumn(bBadge, 1);
            topRow.Children.Add(bBadge);
            topCardInner.Children.Add(topRow);

            Border healthTrack = new Border();
            healthTrack.Height = 12;
            healthTrack.CornerRadius = new CornerRadius(6);
            healthTrack.Margin = new Thickness(0, 12, 0, 14);
            healthTrack.ClipToBounds = true;
            healthTrack.SetResourceReference(Border.BackgroundProperty, "TrackBgBrush");

            double healthRatio = total > 0 ? Math.Min(1.0, Math.Max(0.0, optimal / (double)total)) : 0.0;
            Grid healthBarGrid = new Grid();
            healthBarGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(Math.Max(0.001, healthRatio), GridUnitType.Star) });
            healthBarGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(Math.Max(0.001, 1.0 - healthRatio), GridUnitType.Star) });

            Border healthFill = new Border();
            healthFill.Height = 12;
            healthFill.CornerRadius = new CornerRadius(6);
            healthFill.SetResourceReference(Border.BackgroundProperty, issues == 0 ? "StatusOkFgBrush" : "AccentPrimaryBrush");
            Grid.SetColumn(healthFill, 0);
            healthBarGrid.Children.Add(healthFill);
            healthTrack.Child = healthBarGrid;
            topCardInner.Children.Add(healthTrack);

            WrapPanel btnRow = new WrapPanel();
            btnRow.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ThrOptimizeBtn, Icons.Play, ClayButtonKind.Primary, delegate { RunThrottleAction("throttle-optimize"); }, 14, new Thickness(15, 9, 15, 9))));
            btnRow.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ThrRestoreBtn, Icons.Restore, ClayButtonKind.Soft, delegate { RunThrottleAction("throttle-restore"); }, 14, new Thickness(15, 9, 15, 9))));
            btnRow.Children.Add(ClayControls.CreateClayButton(s.ThrRescanBtn, Icons.Refresh, ClayButtonKind.Ghost, delegate { LoadThrottleStatus(); }, 14, new Thickness(15, 9, 15, 9)));
            topCardInner.Children.Add(btnRow);

            Border hero = ClayControls.CreateClayCard(topCardInner, 24, new Thickness(20), true, true);
            hero.Margin = new Thickness(0, 0, 0, 16);
            stack.Children.Add(hero);

            object[] items = BridgeClient.GetArray(_throttleData, "Items");
            Grid itemGrid = new Grid();
            itemGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            itemGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(14) });
            itemGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

            for (int i = 0; i < items.Length; i++)
            {
                Dictionary<string, object> item = items[i] as Dictionary<string, object>;
                if (item == null) continue;

                int rowIdx = i / 2;
                int colIdx = (i % 2) * 2;
                while (itemGrid.RowDefinitions.Count <= rowIdx)
                {
                    itemGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
                }

                Border tile = BuildThrottleItemCard(item, s);
                tile.Margin = new Thickness(0, 0, 0, 12);
                Grid.SetRow(tile, rowIdx);
                Grid.SetColumn(tile, colIdx);
                itemGrid.Children.Add(tile);
            }

            stack.Children.Add(itemGrid);
            return stack;
        }

        private Border BuildThrottleItemCard(Dictionary<string, object> item, UiStrings s)
        {
            string name = BridgeClient.GetString(item, "Name");
            string status = BridgeClient.GetString(item, "Status");
            string disp = BridgeClient.GetString(item, "DisplayVal");
            string opt = BridgeClient.GetString(item, "OptimalVal");
            string desc = BridgeClient.GetString(item, "Description");

            string badgeText = s.BadgeInfo;
            string bgKey = "StatusInfoBgBrush";
            string fgKey = "StatusInfoFgBrush";
            if (string.Equals(status, "Optimal", StringComparison.OrdinalIgnoreCase))
            {
                badgeText = s.BadgeOptimal;
                bgKey = "StatusOkBgBrush";
                fgKey = "StatusOkFgBrush";
            }
            else if (string.Equals(status, "Throttled", StringComparison.OrdinalIgnoreCase))
            {
                badgeText = s.BadgeThrottled;
                bgKey = "StatusErrBgBrush";
                fgKey = "StatusErrFgBrush";
            }
            else if (string.Equals(status, "Warning", StringComparison.OrdinalIgnoreCase))
            {
                badgeText = s.BadgeWarning;
                bgKey = "StatusWarnBgBrush";
                fgKey = "StatusWarnFgBrush";
            }

            StackPanel inner = new StackPanel();
            Grid head = new Grid();
            head.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            head.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            TextBlock nameTb = new TextBlock();
            nameTb.Text = name;
            nameTb.FontSize = 13.5;
            nameTb.FontWeight = FontWeights.Bold;
            nameTb.TextWrapping = TextWrapping.Wrap;
            nameTb.Margin = new Thickness(0, 0, 8, 0);
            nameTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(nameTb, 0);
            head.Children.Add(nameTb);

            Border badge = ClayControls.CreateBadge(badgeText, bgKey, fgKey);
            badge.VerticalAlignment = VerticalAlignment.Top;
            Grid.SetColumn(badge, 1);
            head.Children.Add(badge);
            inner.Children.Add(head);

            TextBlock valTb = new TextBlock();
            valTb.Text = string.Format("{0}: {1}  |  {2}: {3}", s.ThrCurrentLabel, disp, s.ThrOptimalLabel, opt);
            valTb.FontSize = 12;
            valTb.FontWeight = FontWeights.SemiBold;
            valTb.Margin = new Thickness(0, 8, 0, 4);
            valTb.TextWrapping = TextWrapping.Wrap;
            valTb.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
            inner.Children.Add(valTb);

            TextBlock descTb = new TextBlock();
            descTb.Text = desc;
            descTb.FontSize = 12;
            descTb.TextWrapping = TextWrapping.Wrap;
            descTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            inner.Children.Add(descTb);

            return ClayControls.CreateClayCard(inner, 20, new Thickness(16, 14, 16, 14), false, true);
        }

        // ==================== PAGE 5: CS2 PREPARATION ====================
        private UIElement BuildCs2Page()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();
            stack.Children.Add(MakePageHeader(s.Cs2Title, s.Cs2Sub));

            // Path Picker + Hardware Card
            StackPanel exeStack = new StackPanel();
            TextBlock exeLabel = new TextBlock();
            exeLabel.Text = s.Cs2ExeLabel;
            exeLabel.FontSize = 13;
            exeLabel.FontWeight = FontWeights.Bold;
            exeLabel.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            exeStack.Children.Add(exeLabel);

            Grid pathRow = new Grid();
            pathRow.Margin = new Thickness(0, 8, 0, 10);
            pathRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            pathRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            pathRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            Border boxWrap = new Border();
            boxWrap.CornerRadius = new CornerRadius(14);
            boxWrap.BorderThickness = new Thickness(1.5);
            boxWrap.Padding = new Thickness(10, 6, 10, 6);
            boxWrap.SetResourceReference(Border.BackgroundProperty, "InputBgBrush");
            boxWrap.SetResourceReference(Border.BorderBrushProperty, "InputBorderBrush");

            TextBox exeBox = new TextBox();
            exeBox.BorderThickness = new Thickness(0);
            exeBox.Background = Brushes.Transparent;
            exeBox.FontSize = 12.5;
            exeBox.Text = _selectedCs2ExePath;
            exeBox.SetResourceReference(TextBox.ForegroundProperty, "TextPrimaryBrush");
            exeBox.TextChanged += delegate { _selectedCs2ExePath = exeBox.Text; };
            boxWrap.Child = exeBox;
            Grid.SetColumn(boxWrap, 0);
            pathRow.Children.Add(boxWrap);

            Button browseExeBtn = ClayControls.CreateClayButton(s.Cs2BrowseExe, Icons.Folder, ClayButtonKind.Soft, delegate
            {
                OpenFileDialog ofd = new OpenFileDialog();
                ofd.Filter = "CS2 Executable (cs2.exe)|cs2.exe|Executables (*.exe)|*.exe";
                if (ofd.ShowDialog(this) == true)
                {
                    _selectedCs2ExePath = ofd.FileName;
                    exeBox.Text = ofd.FileName;
                    LoadCs2Status();
                }
            }, 14, new Thickness(14, 8, 14, 8));
            browseExeBtn.Margin = new Thickness(10, 0, 8, 0);
            Grid.SetColumn(browseExeBtn, 1);
            pathRow.Children.Add(browseExeBtn);

            Button inspectBtn = ClayControls.CreateClayButton(s.Cs2DetectRefresh, Icons.Refresh, ClayButtonKind.Primary, delegate { LoadCs2Status(); }, 14, new Thickness(14, 8, 14, 8));
            Grid.SetColumn(inspectBtn, 2);
            pathRow.Children.Add(inspectBtn);
            exeStack.Children.Add(pathRow);

            // Hardware line
            Dictionary<string, object> hw = null;
            string prepPhase = "NotApplied";
            string prioPhase = "NotApplied";
            if (_cs2StatusData != null)
            {
                bool detected = BridgeClient.GetBool(_cs2StatusData, "Cs2Detected");
                Dictionary<string, object> st = BridgeClient.GetDict(_cs2StatusData, "Status");
                if (detected && st != null)
                {
                    prepPhase = BridgeClient.GetString(st, "Phase");
                    Dictionary<string, object> prio = BridgeClient.GetDict(st, "Priority");
                    if (prio != null) prioPhase = BridgeClient.GetString(prio, "Phase");
                    Dictionary<string, object> ctx = BridgeClient.GetDict(st, "Context");
                    if (ctx != null)
                    {
                        hw = ctx;
                        string resolved = BridgeClient.GetString(ctx, "ExePath");
                        if (!string.IsNullOrEmpty(resolved) && string.IsNullOrEmpty(_selectedCs2ExePath))
                        {
                            _selectedCs2ExePath = resolved;
                            exeBox.Text = resolved;
                        }
                    }
                }
                else
                {
                    hw = BridgeClient.GetDict(_cs2StatusData, "Hardware");
                }
            }

            if (hw != null)
            {
                TextBlock hwTb = new TextBlock();
                hwTb.Text = string.Format("CPU: {0}  |  GPU: {1}  |  Driver: {2}  |  AC: {3}  |  Prep: {4}  |  Priority: {5}",
                    BridgeClient.GetString(hw, "CPU"),
                    BridgeClient.GetString(hw, "GPU"),
                    BridgeClient.GetString(hw, "DriverVersion"),
                    BridgeClient.GetBool(hw, "ACPower") ? "AC" : "Battery",
                    prepPhase,
                    prioPhase);
                hwTb.FontSize = 12;
                hwTb.TextWrapping = TextWrapping.Wrap;
                hwTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                exeStack.Children.Add(hwTb);
            }

            Border cs2Card = ClayControls.CreateClayCard(exeStack, 22, new Thickness(20, 16, 20, 16), false, true);
            cs2Card.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(cs2Card);

            // Actions Grid
            StackPanel actStack = new StackPanel();
            WrapPanel prepButtons = new WrapPanel();
            prepButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.Cs2PlanBtn, Icons.Dashboard, ClayButtonKind.Soft, delegate { RunCs2Action("cs2-plan", false, null); }, 14, new Thickness(14, 9, 14, 9))));
            prepButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.Cs2OptimizeBtn, Icons.Play, ClayButtonKind.Primary, delegate
            {
                if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.Cs2OptimizeBtn, s.Cs2Sub, s.Cs2OptimizeBtn, "APPLY", false))
                {
                    RunCs2Action("cs2-optimize", true, null);
                }
            }, 14, new Thickness(14, 9, 14, 9))));
            prepButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.Cs2RestoreAllBtn, Icons.Restore, ClayButtonKind.Ghost, delegate { RunCs2Action("cs2-restore", false, null); }, 14, new Thickness(14, 9, 14, 9))));
            actStack.Children.Add(prepButtons);

            WrapPanel prioButtons = new WrapPanel();
            prioButtons.Margin = new Thickness(0, 10, 0, 0);
            prioButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.Cs2PriorityPlanBtn, Icons.Dashboard, ClayButtonKind.Soft, delegate { RunCs2Action("cs2-priority-plan", false, null); }, 14, new Thickness(14, 9, 14, 9))));
            prioButtons.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.Cs2PriorityApplyBtn, Icons.Play, ClayButtonKind.Primary, delegate
            {
                if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.Cs2PriorityApplyBtn, s.Cs2Sub, s.Cs2PriorityApplyBtn, "APPLY", false))
                {
                    RunCs2Action("cs2-priority-apply", true, null);
                }
            }, 14, new Thickness(14, 9, 14, 9))));
            prioButtons.Children.Add(ClayControls.CreateClayButton(s.Cs2PriorityRestoreBtn, Icons.Restore, ClayButtonKind.Ghost, delegate { RunCs2Action("cs2-priority-restore", false, null); }, 14, new Thickness(14, 9, 14, 9)));
            actStack.Children.Add(prioButtons);

            Border actCard = ClayControls.CreateClayCard(actStack, 22, new Thickness(18, 16, 18, 16), false, true);
            actCard.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(actCard);

            if (_cs2PlanData != null)
            {
                Dictionary<string, object> plan = BridgeClient.GetDict(_cs2PlanData, "Plan");
                object[] steps = BridgeClient.GetArray(plan, "Steps");
                if (steps.Length > 0)
                {
                    StackPanel pList = new StackPanel();
                    TextBlock pt = new TextBlock();
                    pt.Text = s.Cs2PlanBtn;
                    pt.FontSize = 14;
                    pt.FontWeight = FontWeights.Bold;
                    pt.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
                    pList.Children.Add(pt);

                    foreach (object stepObj in steps)
                    {
                        Dictionary<string, object> st = stepObj as Dictionary<string, object>;
                        if (st == null) continue;
                        string target = BridgeClient.GetString(st, "Target");
                        string kind = BridgeClient.GetString(st, "Kind");
                        TextBlock line = new TextBlock();
                        line.Text = string.Format("• [{0}] {1}", kind, target);
                        line.FontSize = 12.5;
                        line.Margin = new Thickness(0, 4, 0, 0);
                        line.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                        pList.Children.Add(line);
                    }
                    Border pCard = ClayControls.CreateClayCard(pList, 20, new Thickness(18, 14, 18, 14), true, true);
                    pCard.Margin = new Thickness(0, 0, 0, 14);
                    stack.Children.Add(pCard);
                }
            }

            // Read-Only NIP Auditor Card
            StackPanel nipStack = new StackPanel();
            Grid nipHead = new Grid();
            nipHead.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            nipHead.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            TextBlock nipTitle = new TextBlock();
            nipTitle.Text = s.Cs2AuditTitle;
            nipTitle.FontSize = 15;
            nipTitle.FontWeight = FontWeights.Bold;
            nipTitle.VerticalAlignment = VerticalAlignment.Center;
            nipTitle.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(nipTitle, 0);
            nipHead.Children.Add(nipTitle);

            Button nipBtn = ClayControls.CreateClayButton(s.Cs2BrowseNip, Icons.Folder, ClayButtonKind.Soft, delegate
            {
                OpenFileDialog ofd = new OpenFileDialog();
                ofd.Filter = "NVIDIA Profile (*.nip)|*.nip";
                if (ofd.ShowDialog(this) == true)
                {
                    RunCs2Action("cs2-nip-audit", false, ofd.FileName);
                }
            }, 14, new Thickness(14, 8, 14, 8));
            Grid.SetColumn(nipBtn, 1);
            nipHead.Children.Add(nipBtn);
            nipStack.Children.Add(nipHead);

            if (_cs2NipAuditData != null)
            {
                Dictionary<string, object> audit = BridgeClient.GetDict(_cs2NipAuditData, "Audit");
                if (audit != null)
                {
                    TextBlock auditExpl = new TextBlock();
                    auditExpl.Text = BridgeClient.GetString(audit, "Explanation");
                    auditExpl.FontSize = 12.5;
                    auditExpl.Margin = new Thickness(0, 8, 0, 6);
                    auditExpl.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                    nipStack.Children.Add(auditExpl);

                    foreach (object profObj in BridgeClient.GetArray(audit, "Profiles"))
                    {
                        Dictionary<string, object> prof = profObj as Dictionary<string, object>;
                        if (prof == null) continue;
                        foreach (object setObj in BridgeClient.GetArray(prof, "Settings"))
                        {
                            Dictionary<string, object> set = setObj as Dictionary<string, object>;
                            if (set == null) continue;
                            bool approved = BridgeClient.GetBool(set, "Approved");
                            TextBlock itemTb = new TextBlock();
                            itemTb.Text = string.Format("[{0}] ID {1} = {2} — {3}",
                                approved ? s.Cs2ApprovedBadge : s.Cs2ExcludedBadge,
                                BridgeClient.GetString(set, "Id"),
                                BridgeClient.GetString(set, "Value"),
                                BridgeClient.GetString(set, "Reason"));
                            itemTb.FontSize = 12;
                            itemTb.TextWrapping = TextWrapping.Wrap;
                            itemTb.Margin = new Thickness(0, 3, 0, 0);
                            itemTb.SetResourceReference(TextBlock.ForegroundProperty, approved ? "StatusOkFgBrush" : "TextMutedBrush");
                            nipStack.Children.Add(itemTb);
                        }
                    }
                }
            }

            Border nipCard = ClayControls.CreateClayCard(nipStack, 22, new Thickness(18, 16, 18, 16), false, true);
            nipCard.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(nipCard);

            object[] tips = BridgeClient.GetArray(_cs2StatusData, "TipLines");
            if (tips.Length > 0)
            {
                StackPanel tipList = new StackPanel();
                TextBlock tt = new TextBlock();
                tt.Text = s.Cs2TipsTitle;
                tt.FontSize = 14.5;
                tt.FontWeight = FontWeights.Bold;
                tt.Margin = new Thickness(0, 0, 0, 6);
                tt.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
                tipList.Children.Add(tt);

                foreach (object lineObj in tips)
                {
                    TextBlock tipTb = new TextBlock();
                    tipTb.Text = "• " + Convert.ToString(lineObj);
                    tipTb.FontSize = 12;
                    tipTb.TextWrapping = TextWrapping.Wrap;
                    tipTb.Margin = new Thickness(0, 3, 0, 0);
                    tipTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
                    tipList.Children.Add(tipTb);
                }
                stack.Children.Add(ClayControls.CreateClayCard(tipList, 22, new Thickness(18, 16, 18, 16), false, true));
            }

            return stack;
        }

        // ==================== PAGE 6: OPTIONAL TOOLS ====================
        private UIElement BuildToolsPage()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            StackPanel stack = new StackPanel();
            stack.Children.Add(MakePageHeader(s.ToolsTitle, s.ToolsSub));

            // 1. Chris Titus WinUtil
            StackPanel winUtilInner = new StackPanel();
            TextBlock wt = new TextBlock();
            wt.Text = s.WinUtilTitle;
            wt.FontSize = 16;
            wt.FontWeight = FontWeights.Bold;
            wt.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            winUtilInner.Children.Add(wt);

            TextBlock wd = new TextBlock();
            wd.Text = s.WinUtilDesc + " (https://github.com/ChrisTitusTech/winutil)";
            wd.FontSize = 12.5;
            wd.TextWrapping = TextWrapping.Wrap;
            wd.Margin = new Thickness(0, 6, 0, 14);
            wd.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            winUtilInner.Children.Add(wd);

            Button wLaunch = ClayControls.CreateClayButton(s.WinUtilLaunch, Icons.Play, ClayButtonKind.Primary, delegate
            {
                if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.WinUtilTitle, s.WinUtilDesc, s.WinUtilLaunch, null, true))
                {
                    RunToolAction("winutil-launch", null, true);
                }
            }, 14, new Thickness(15, 9, 15, 9));
            wLaunch.HorizontalAlignment = HorizontalAlignment.Left;
            winUtilInner.Children.Add(wLaunch);

            Border wCard = ClayControls.CreateClayCard(winUtilInner, 22, new Thickness(20), false, true);
            wCard.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(wCard);

            // 2. Mole CLI
            Dictionary<string, object> moleInfo = BridgeClient.GetDict(_toolsData, "Mole");
            bool moleInstalled = BridgeClient.GetBool(moleInfo, "Installed");
            string moleVer = BridgeClient.GetString(moleInfo, "Version");
            string moleBadge = moleInstalled
                ? (s.ToolInstalledBadge + (string.IsNullOrEmpty(moleVer) ? string.Empty : " v" + moleVer))
                : s.ToolMissingBadge;

            StackPanel moleInner = new StackPanel();
            moleInner.Children.Add(BuildToolCardHeader(s.MoleTitle, moleBadge, moleInstalled));
            TextBlock md = new TextBlock();
            md.Text = s.MoleDesc;
            md.FontSize = 12.5;
            md.TextWrapping = TextWrapping.Wrap;
            md.Margin = new Thickness(0, 6, 0, 12);
            md.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            moleInner.Children.Add(md);

            Border moleCheckBanner = BuildToolCheckBanner(_moleCheckData, "LatestVersion", s);
            if (moleCheckBanner != null)
            {
                moleInner.Children.Add(moleCheckBanner);
            }

            WrapPanel moleBtns = new WrapPanel();
            if (moleInstalled)
            {
                moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolOpen, Icons.Play, ClayButtonKind.Primary, delegate { RunToolAction("mole-action", "open", false); }, 14, new Thickness(14, 8, 14, 8))));
                moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolPreview, Icons.Dashboard, ClayButtonKind.Soft, delegate { RunToolAction("mole-action", "preview", false); }, 14, new Thickness(14, 8, 14, 8))));
                moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolAnalyze, Icons.Throttle, ClayButtonKind.Soft, delegate { RunToolAction("mole-action", "analyze", false); }, 14, new Thickness(14, 8, 14, 8))));
                if (_moleCheckData != null && BridgeClient.GetBool(_moleCheckData, "UpdateAvailable"))
                {
                    string uLabel = string.Format(s.ToolUpdateNowFmt, BridgeClient.GetString(_moleCheckData, "InstalledVersion"), BridgeClient.GetString(_moleCheckData, "LatestVersion"));
                    moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(uLabel, Icons.Refresh, ClayButtonKind.Primary, delegate
                    {
                        if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.MoleTitle, uLabel, s.ToolUpdate, null, false))
                        {
                            RunToolAction("mole-action", "update", true);
                        }
                    }, 14, new Thickness(14, 8, 14, 8))));
                }
                moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolRemove, Icons.Close, ClayButtonKind.Danger, delegate
                {
                    if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.MoleTitle, s.ToolRemove, s.ToolRemove, null, true))
                    {
                        RunToolAction("mole-action", "remove", true);
                    }
                }, 14, new Thickness(14, 8, 14, 8))));
            }
            else
            {
                moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolInstall, Icons.Play, ClayButtonKind.Primary, delegate
                {
                    if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.MoleTitle, s.MoleDesc, s.ToolInstall, null, false))
                    {
                        RunToolAction("mole-action", "install", true);
                    }
                }, 14, new Thickness(14, 8, 14, 8))));
            }
            moleBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolCheckUpdate, Icons.Refresh, ClayButtonKind.Ghost, delegate { RunToolAction("mole-action", "check", false); }, 14, new Thickness(14, 8, 14, 8))));
            moleBtns.Children.Add(ClayControls.CreateClayButton(s.ToolOpenCliManager, Icons.Terminal, ClayButtonKind.Ghost, delegate { RunToolAction("mole-action", "manager", false); }, 14, new Thickness(14, 8, 14, 8)));
            moleInner.Children.Add(moleBtns);

            Border mCard = ClayControls.CreateClayCard(moleInner, 22, new Thickness(20), false, true);
            mCard.Margin = new Thickness(0, 0, 0, 14);
            stack.Children.Add(mCard);

            // 3. Win11Debloat
            Dictionary<string, object> debloatInfo = BridgeClient.GetDict(_toolsData, "Win11Debloat");
            bool debInstalled = BridgeClient.GetBool(debloatInfo, "Installed");
            string debVer = BridgeClient.GetString(debloatInfo, "VersionText");
            string debBadge = debInstalled
                ? (s.ToolInstalledBadge + (string.IsNullOrEmpty(debVer) ? string.Empty : " " + debVer))
                : s.ToolMissingBadge;

            StackPanel debInner = new StackPanel();
            debInner.Children.Add(BuildToolCardHeader(s.DebloatTitle, debBadge, debInstalled));
            TextBlock dd = new TextBlock();
            dd.Text = s.DebloatDesc;
            dd.FontSize = 12.5;
            dd.TextWrapping = TextWrapping.Wrap;
            dd.Margin = new Thickness(0, 6, 0, 12);
            dd.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            debInner.Children.Add(dd);

            Border debloatCheckBanner = BuildToolCheckBanner(_debloatCheckData, "LatestTag", s);
            if (debloatCheckBanner != null)
            {
                debInner.Children.Add(debloatCheckBanner);
            }

            WrapPanel debBtns = new WrapPanel();
            if (debInstalled)
            {
                debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolOpen, Icons.Play, ClayButtonKind.Primary, delegate
                {
                    if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.DebloatTitle, s.DebloatDesc, s.ToolOpen, null, true))
                    {
                        RunToolAction("debloat-action", "open", true);
                    }
                }, 14, new Thickness(14, 8, 14, 8))));
                debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolPreview, Icons.Dashboard, ClayButtonKind.Soft, delegate { RunToolAction("debloat-action", "preview", false); }, 14, new Thickness(14, 8, 14, 8))));
                if (_debloatCheckData != null && BridgeClient.GetBool(_debloatCheckData, "UpdateAvailable"))
                {
                    string dLabel = string.Format(s.ToolUpdateNowFmt, BridgeClient.GetString(_debloatCheckData, "InstalledVersion"), BridgeClient.GetString(_debloatCheckData, "LatestTag"));
                    debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(dLabel, Icons.Refresh, ClayButtonKind.Primary, delegate
                    {
                        if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.DebloatTitle, dLabel, s.ToolUpdate, null, false))
                        {
                            RunToolAction("debloat-action", "update", true);
                        }
                    }, 14, new Thickness(14, 8, 14, 8))));
                }
                debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolRemove, Icons.Close, ClayButtonKind.Danger, delegate
                {
                    if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.DebloatTitle, s.ToolRemove, s.ToolRemove, null, true))
                    {
                        RunToolAction("debloat-action", "remove", true);
                    }
                }, 14, new Thickness(14, 8, 14, 8))));
            }
            else
            {
                debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolInstall, Icons.Play, ClayButtonKind.Primary, delegate
                {
                    if (ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.DebloatTitle, s.DebloatDesc, s.ToolInstall, null, false))
                    {
                        RunToolAction("debloat-action", "install", true);
                    }
                }, 14, new Thickness(14, 8, 14, 8))));
            }
            debBtns.Children.Add(WithRightMargin(ClayControls.CreateClayButton(s.ToolCheckUpdate, Icons.Refresh, ClayButtonKind.Ghost, delegate { RunToolAction("debloat-action", "check", false); }, 14, new Thickness(14, 8, 14, 8))));
            debBtns.Children.Add(ClayControls.CreateClayButton(s.ToolOpenCliManager, Icons.Terminal, ClayButtonKind.Ghost, delegate { RunToolAction("debloat-action", "manager", false); }, 14, new Thickness(14, 8, 14, 8)));
            debInner.Children.Add(debBtns);

            stack.Children.Add(ClayControls.CreateClayCard(debInner, 22, new Thickness(20), false, true));
            return stack;
        }

        private Border BuildToolCheckBanner(Dictionary<string, object> checkData, string latestKey, UiStrings s)
        {
            if (checkData == null)
            {
                return null;
            }

            bool ok = BridgeClient.GetBool(checkData, "Ok");
            string bgKey;
            string fgKey;
            string iconPath;
            string text;

            if (!ok)
            {
                bgKey = "StatusErrBgBrush";
                fgKey = "StatusErrFgBrush";
                iconPath = Icons.Warning;
                string rawErr = BridgeClient.GetString(checkData, "Message");
                text = string.Format(s.ToolStatusCheckFailedFmt, string.IsNullOrEmpty(rawErr) ? "Offline / GitHub error" : rawErr);
            }
            else
            {
                bool installed = BridgeClient.GetBool(checkData, "Installed");
                bool updateAvail = BridgeClient.GetBool(checkData, "UpdateAvailable");
                bool versionUnknown = BridgeClient.GetBool(checkData, "VersionUnknown");
                string instVer = BridgeClient.GetString(checkData, "InstalledVersion");
                string latestVer = BridgeClient.GetString(checkData, latestKey);

                if (!installed)
                {
                    bgKey = "StatusInfoBgBrush";
                    fgKey = "StatusInfoFgBrush";
                    iconPath = Icons.Tools;
                    text = string.Format(s.ToolStatusNotInstalledFmt, latestVer);
                }
                else if (versionUnknown || string.IsNullOrEmpty(instVer))
                {
                    bgKey = "StatusWarnBgBrush";
                    fgKey = "StatusWarnFgBrush";
                    iconPath = Icons.Warning;
                    text = string.Format(s.ToolStatusUnknownVerFmt, latestVer);
                }
                else if (updateAvail)
                {
                    bgKey = "StatusWarnBgBrush";
                    fgKey = "StatusWarnFgBrush";
                    iconPath = Icons.Refresh;
                    text = string.Format(s.ToolStatusUpdateAvailFmt, instVer, latestVer);
                }
                else
                {
                    bgKey = "StatusOkBgBrush";
                    fgKey = "StatusOkFgBrush";
                    iconPath = Icons.Check;
                    text = string.Format(s.ToolStatusUpToDateFmt, instVer);
                }
            }

            Border banner = new Border();
            banner.CornerRadius = new CornerRadius(14);
            banner.Padding = new Thickness(12, 8, 12, 8);
            banner.Margin = new Thickness(0, 0, 0, 12);
            banner.SetResourceReference(Border.BackgroundProperty, bgKey);

            Grid row = new Grid();
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

            FrameworkElement ic = ClayControls.MakeIcon(iconPath, 14, fgKey) as FrameworkElement;
            if (ic != null)
            {
                ic.Margin = new Thickness(0, 2, 8, 0);
                ic.VerticalAlignment = VerticalAlignment.Top;
                Grid.SetColumn(ic, 0);
                row.Children.Add(ic);
            }
            TextBlock tb = new TextBlock();
            tb.Text = text;
            tb.FontSize = 12.5;
            tb.FontWeight = FontWeights.SemiBold;
            tb.TextWrapping = TextWrapping.Wrap;
            tb.VerticalAlignment = VerticalAlignment.Center;
            tb.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
            Grid.SetColumn(tb, 1);
            row.Children.Add(tb);

            banner.Child = row;
            return banner;
        }

        private Grid BuildToolCardHeader(string title, string badgeText, bool installed)
        {
            Grid g = new Grid();
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            TextBlock tb = new TextBlock();
            tb.Text = title;
            tb.FontSize = 16;
            tb.FontWeight = FontWeights.Bold;
            tb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            Grid.SetColumn(tb, 0);
            g.Children.Add(tb);

            Border b = ClayControls.CreateBadge(
                badgeText,
                installed ? "StatusOkBgBrush" : "AccentSoftBrush",
                installed ? "StatusOkFgBrush" : "AccentSoftTextBrush");
            Grid.SetColumn(b, 1);
            g.Children.Add(b);
            return g;
        }

        // ==================== SHARED UI HELPERS ====================
        private UIElement MakePageHeader(string title, string sub)
        {
            StackPanel sp = new StackPanel();
            sp.Margin = new Thickness(0, 0, 0, 14);
            TextBlock t = new TextBlock();
            t.Text = title;
            t.FontSize = 20;
            t.FontWeight = FontWeights.Bold;
            t.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            sp.Children.Add(t);

            TextBlock st = new TextBlock();
            st.Text = sub;
            st.FontSize = 12.5;
            st.TextWrapping = TextWrapping.Wrap;
            st.Margin = new Thickness(0, 3, 0, 0);
            st.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            sp.Children.Add(st);
            return sp;
        }

        private TextBlock MakeSectionTitle(string title)
        {
            TextBlock tb = new TextBlock();
            tb.Text = title;
            tb.FontSize = 14;
            tb.FontWeight = FontWeights.Bold;
            tb.Margin = new Thickness(2, 6, 0, 10);
            tb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            return tb;
        }

        private Border CreateMetricCard(string label, string value, string sub, string bgKey, string fgKey)
        {
            StackPanel sp = new StackPanel();
            TextBlock lTb = new TextBlock();
            lTb.Text = label;
            lTb.FontSize = 12;
            lTb.FontWeight = FontWeights.SemiBold;
            lTb.SetResourceReference(TextBlock.ForegroundProperty, "TextMutedBrush");
            sp.Children.Add(lTb);

            TextBlock vTb = new TextBlock();
            vTb.Text = value;
            vTb.FontSize = 15.5;
            vTb.FontWeight = FontWeights.Bold;
            vTb.TextWrapping = TextWrapping.Wrap;
            vTb.Margin = new Thickness(0, 6, 0, 8);
            vTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            sp.Children.Add(vTb);

            Border pill = ClayControls.CreateBadge(sub, bgKey, fgKey);
            pill.HorizontalAlignment = HorizontalAlignment.Left;
            sp.Children.Add(pill);

            return ClayControls.CreateClayCard(sp, 22, new Thickness(18, 16, 18, 16), false, true);
        }

        private Border CreateQuickActionCard(string title, string sub, string iconPath, ClayButtonKind kind, RoutedEventHandler onClick)
        {
            Grid g = new Grid();
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            StackPanel text = new StackPanel();
            text.VerticalAlignment = VerticalAlignment.Center;
            TextBlock tTb = new TextBlock();
            tTb.Text = title;
            tTb.FontSize = 14;
            tTb.FontWeight = FontWeights.Bold;
            tTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            text.Children.Add(tTb);

            TextBlock sTb = new TextBlock();
            sTb.Text = sub;
            sTb.FontSize = 12;
            sTb.TextWrapping = TextWrapping.Wrap;
            sTb.Margin = new Thickness(0, 4, 10, 0);
            sTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            text.Children.Add(sTb);
            Grid.SetColumn(text, 0);
            g.Children.Add(text);

            Button go = ClayControls.CreateClayButton(null, iconPath, kind, onClick, 15, new Thickness(12));
            go.VerticalAlignment = VerticalAlignment.Center;
            Grid.SetColumn(go, 1);
            g.Children.Add(go);

            return ClayControls.CreateClayCard(g, 22, new Thickness(18, 16, 18, 16), false, true);
        }

        private FrameworkElement WithRightMargin(FrameworkElement el)
        {
            el.Margin = new Thickness(0, 0, 8, 8);
            return el;
        }

        // ==================== ASYNC ENGINE INVOCATIONS ====================
        private void RefreshInitialData()
        {
            RunBridgeAction("dashboard", null, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _dashboardData = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void RefreshDashboard()
        {
            RefreshInitialData();
        }

        private void RunDnsAutoAction()
        {
            RunBridgeAction("dns-auto", null, delegate(BridgeResponse resp)
            {
                if (resp.Data != null)
                {
                    _dnsProbeData = resp.Data;
                    Dictionary<string, object> dash = BridgeClient.GetDict(resp.Data, "Dashboard");
                    if (dash != null)
                    {
                        _dashboardData = dash;
                    }
                    RenderCurrentPage(false);
                }
            });
        }

        private void RunSimpleDnsAction(string action)
        {
            RunBridgeAction(action, null, delegate(BridgeResponse resp)
            {
                if (resp.Data != null)
                {
                    Dictionary<string, object> dash = BridgeClient.GetDict(resp.Data, "Dashboard");
                    if (dash != null)
                    {
                        _dashboardData = dash;
                    }
                    RenderCurrentPage(false);
                }
            });
        }

        private void LoadCleanupCatalog()
        {
            Dictionary<string, string> args = new Dictionary<string, string>();
            if (_detailedCleanupLogs) args["DetailedCleanupLogs"] = null;
            RunBridgeAction("cleanup-catalog", args, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _cleanupCatalogData = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void RunCleanupAction(string key, bool confirmed, string label, string confirmationType)
        {
            Dictionary<string, string> args = new Dictionary<string, string>();
            args["CleanupChoice"] = key;
            if (confirmed) args["Confirmed"] = null;
            if (_detailedCleanupLogs) args["DetailedCleanupLogs"] = null;
            RunBridgeAction("cleanup-run", args, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _lastCleanupResult = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void LoadThrottleStatus()
        {
            RunBridgeAction("throttle-status", null, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _throttleData = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void RunThrottleAction(string action)
        {
            RunBridgeAction(action, null, delegate(BridgeResponse resp)
            {
                if (resp.Data != null)
                {
                    Dictionary<string, object> st = BridgeClient.GetDict(resp.Data, "Status");
                    if (st != null)
                    {
                        _throttleData = st;
                    }
                    RenderCurrentPage(false);
                }
            });
        }

        private void LoadCs2Status()
        {
            Dictionary<string, string> args = new Dictionary<string, string>();
            if (!string.IsNullOrWhiteSpace(_selectedCs2ExePath))
            {
                args["Cs2Exe"] = _selectedCs2ExePath.Trim();
            }
            RunBridgeAction("cs2-status", args, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _cs2StatusData = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void RunCs2Action(string action, bool confirmed, string nipPath)
        {
            Dictionary<string, string> args = new Dictionary<string, string>();
            if (!string.IsNullOrWhiteSpace(_selectedCs2ExePath))
            {
                args["Cs2Exe"] = _selectedCs2ExePath.Trim();
            }
            if (confirmed)
            {
                args["Confirmed"] = null;
            }
            if (!string.IsNullOrEmpty(nipPath))
            {
                args["NipPath"] = nipPath;
            }
            RunBridgeAction(action, args, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    if (action == "cs2-plan" || action == "cs2-priority-plan")
                    {
                        _cs2PlanData = resp.Data;
                    }
                    else if (action == "cs2-nip-audit")
                    {
                        _cs2NipAuditData = resp.Data;
                    }
                    else
                    {
                        LoadCs2Status();
                    }
                    RenderCurrentPage(false);
                }
            });
        }

        private void LoadToolsStatus()
        {
            RunBridgeAction("tools-status", null, delegate(BridgeResponse resp)
            {
                if (resp.Ok && resp.Data != null)
                {
                    _toolsData = resp.Data;
                    RenderCurrentPage(false);
                }
            });
        }

        private void RunToolAction(string action, string subAction, bool confirmed)
        {
            Dictionary<string, string> args = new Dictionary<string, string>();
            if (!string.IsNullOrEmpty(subAction)) args["ToolSubAction"] = subAction;
            if (confirmed) args["Confirmed"] = null;
            RunBridgeAction(action, args, delegate(BridgeResponse resp)
            {
                if (subAction == "check")
                {
                    Dictionary<string, object> checkPayload;
                    if (resp.Ok && resp.Data != null)
                    {
                        checkPayload = resp.Data;
                    }
                    else
                    {
                        checkPayload = new Dictionary<string, object>();
                        checkPayload["Ok"] = false;
                        checkPayload["Message"] = resp.Message;
                    }

                    if (action == "mole-action")
                    {
                        _moleCheckData = checkPayload;
                    }
                    else if (action == "debloat-action")
                    {
                        _debloatCheckData = checkPayload;
                    }
                    RenderCurrentPage(false);
                    return;
                }

                if (resp.Ok && (subAction == "install" || subAction == "update" || subAction == "remove"))
                {
                    if (action == "mole-action")
                    {
                        _moleCheckData = null;
                    }
                    else if (action == "debloat-action")
                    {
                        _debloatCheckData = null;
                    }
                    LoadToolsStatus();
                }
            });
        }

        private async void RunBridgeAction(string action, Dictionary<string, string> extraArgs, Action<BridgeResponse> onComplete)
        {
            if (_isBusy)
            {
                return;
            }

            UiStrings s = UiStrings.Get(_currentLanguage);
            _isBusy = true;
            _activeCts = new CancellationTokenSource();
            _currentProgressPct = 15;
            UpdateProgressBarWidth();

            _spinnerContainer.Visibility = Visibility.Visible;
            _cancelTaskBtn.Visibility = Visibility.Visible;
            _statusLabelTb.Text = s.BusyStatus + " (" + action + ")";
            _activityWatch.Restart();
            _activityTimer.Start();

            AppendConsoleLine(string.Format(">>> [{0}] {1}", DateTime.Now.ToString("HH:mm:ss"), action));

            try
            {
                BridgeResponse response = await BridgeClient.RunActionAsync(
                    _applicationRoot,
                    action,
                    _currentLanguage,
                    extraArgs,
                    delegate(string logLine)
                    {
                        this.Dispatcher.BeginInvoke(new Action(delegate
                        {
                            AppendConsoleLine(logLine);
                        }));
                    },
                    delegate(BridgeProgressInfo progress)
                    {
                        this.Dispatcher.BeginInvoke(new Action(delegate
                        {
                            if (!string.IsNullOrEmpty(progress.Text))
                            {
                                _statusLabelTb.Text = progress.Text;
                            }
                            _currentProgressPct = progress.Percent;
                            UpdateProgressBarWidth();
                        }));
                    },
                    _activeCts.Token);

                if (string.Equals(response.ErrorCode, "ADMIN_REQUIRED", StringComparison.OrdinalIgnoreCase))
                {
                    AppendConsoleLine("[!] " + response.Message);
                    _statusLabelTb.Text = s.ModalAdminTitle;
                    RequestElevation();
                    return;
                }

                if (response.Ok)
                {
                    _currentProgressPct = 100;
                    UpdateProgressBarWidth();
                    string msg = BridgeClient.GetString(response.Data, "Message");
                    _statusLabelTb.Text = string.IsNullOrEmpty(msg) ? s.ReadyStatus : msg;
                    if (!string.IsNullOrEmpty(msg))
                    {
                        AppendConsoleLine("[OK] " + msg);
                    }
                }
                else
                {
                    _statusLabelTb.Text = string.IsNullOrEmpty(response.Message) ? "Error" : response.Message;
                    AppendConsoleLine("[ERR] " + _statusLabelTb.Text);
                }

                if (onComplete != null)
                {
                    onComplete(response);
                }
            }
            catch (Exception ex)
            {
                _statusLabelTb.Text = ex.Message;
                AppendConsoleLine("[ERR] " + ex.Message);
            }
            finally
            {
                _isBusy = false;
                _activityTimer.Stop();
                _activityWatch.Stop();
                _spinnerContainer.Visibility = Visibility.Collapsed;
                _cancelTaskBtn.Visibility = Visibility.Collapsed;
                if (_activeCts != null)
                {
                    _activeCts.Dispose();
                    _activeCts = null;
                }
            }
        }

        private void RequestElevation()
        {
            UiStrings s = UiStrings.Get(_currentLanguage);
            if (!ClayControls.ShowClayConfirmDialog(this, _currentTheme, _currentLanguage, s.ModalAdminTitle, s.ModalAdminBody, s.ModalAdminConfirm, null, false))
            {
                return;
            }
            try
            {
                if (BridgeClient.TryRelaunchElevated(_applicationRoot, _currentTheme, _currentLanguage, _currentPage))
                {
                    Application.Current.Shutdown();
                }
            }
            catch (Exception ex)
            {
                AppendConsoleLine("[ERR] Elevation failed: " + ex.Message);
            }
        }

        private void OpenClassicCliWindow()
        {
            try
            {
                BridgeClient.LaunchTerminalCli(_applicationRoot, _currentLanguage);
            }
            catch (Exception ex)
            {
                AppendConsoleLine("[ERR] Terminal CLI launch failed: " + ex.Message);
            }
        }

        private void ToggleConsoleDrawer()
        {
            _consoleVisible = !_consoleVisible;
            _consoleDrawer.Visibility = _consoleVisible ? Visibility.Visible : Visibility.Collapsed;
            UpdateChromeTextAndThemeIndicators();
        }

        private void AppendConsoleLine(string line)
        {
            if (_consoleOutputBox == null || string.IsNullOrEmpty(line))
            {
                return;
            }
            if (_consoleOutputBox.Text.Length > 32000)
            {
                _consoleOutputBox.Text = _consoleOutputBox.Text.Substring(_consoleOutputBox.Text.Length - 16000);
            }
            _consoleOutputBox.AppendText(line + Environment.NewLine);
            _consoleScroll.ScrollToEnd();
        }

        private void UpdateProgressBarWidth()
        {
            if (_progressTrack == null || _progressBarFill == null)
            {
                return;
            }
            double w = _progressTrack.ActualWidth;
            double pct = Math.Min(100, Math.Max(0, _currentProgressPct));
            _progressBarFill.Width = (w * pct) / 100.0;
        }

        private void ToggleMaximize()
        {
            this.WindowState = this.WindowState == WindowState.Maximized
                ? WindowState.Normal
                : WindowState.Maximized;
        }

        private static void AnimateButtonScale(ScaleTransform scale, double target, int ms)
        {
            DoubleAnimation anim = new DoubleAnimation(target, TimeSpan.FromMilliseconds(ms));
            CubicEase ease = new CubicEase();
            ease.EasingMode = EasingMode.EaseOut;
            anim.EasingFunction = ease;
            scale.BeginAnimation(ScaleTransform.ScaleXProperty, anim);
            scale.BeginAnimation(ScaleTransform.ScaleYProperty, anim);
        }
    }
}
