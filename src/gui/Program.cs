using System;
using System.Windows;

namespace NetBoostGui
{
    public static class Program
    {
        [STAThread]
        public static int Main(string[] args)
        {
            ThemeMode? initialTheme = null;
            UiLanguage? initialLanguage = null;
            string initialPage = null;

            if (args != null)
            {
                for (int i = 0; i < args.Length; i++)
                {
                    string a = (args[i] ?? string.Empty).ToLowerInvariant();
                    if (a == "--dark" || a == "-dark")
                    {
                        initialTheme = ThemeMode.SakuraDark;
                    }
                    else if (a == "--light" || a == "-light")
                    {
                        initialTheme = ThemeMode.SakuraLight;
                    }
                    else if ((a == "--lang" || a == "-lang") && i + 1 < args.Length)
                    {
                        string val = (args[++i] ?? string.Empty).ToLowerInvariant();
                        if (val == "en") initialLanguage = UiLanguage.EN;
                        else if (val == "vi") initialLanguage = UiLanguage.VI;
                    }
                    else if ((a == "--page" || a == "-page") && i + 1 < args.Length)
                    {
                        initialPage = args[++i];
                    }
                }
            }

            try
            {
                Application app = new Application();
                string root = BridgeClient.ResolveApplicationRoot();
                MainWindow window = new MainWindow(root, true, initialTheme, initialLanguage);
                if (!string.IsNullOrEmpty(initialPage))
                {
                    window.NavigateTo(initialPage);
                }
                return app.Run(window);
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Không thể khởi chạy giao diện NetBoost Command Center.\n\n" + ex.Message,
                    "NetBoost Command Center",
                    MessageBoxButton.OK,
                    MessageBoxImage.Error);
                return 1;
            }
        }
    }
}
