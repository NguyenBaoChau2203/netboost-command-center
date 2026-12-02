using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Effects;

namespace NetBoostGui
{
    public enum ThemeMode
    {
        SakuraLight,
        SakuraDark
    }

    public sealed class ThemePalette
    {
        public ThemeMode Mode;

        public Color CanvasTop;
        public Color CanvasMid;
        public Color CanvasBottom;

        public Color SidebarTop;
        public Color SidebarBottom;

        public Color CardTop;
        public Color CardMid;
        public Color CardBottom;

        public Color CardAltTop;
        public Color CardAltBottom;

        public Color CardBorderTopLeft;
        public Color CardBorderBottomRight;
        public Color CardInnerSheen;
        public Color CardInnerShade;

        public Color ClayShadow;
        public double ClayShadowOpacity;
        public Color ButtonShadow;
        public double ButtonShadowOpacity;

        public Color AccentStart;
        public Color AccentEnd;
        public Color AccentHoverStart;
        public Color AccentHoverEnd;
        public Color AccentText;

        public Color AccentSoftStart;
        public Color AccentSoftEnd;
        public Color AccentSoftText;

        public Color NavActiveStart;
        public Color NavActiveEnd;
        public Color NavActiveText;
        public Color NavHoverBg;

        public Color TextPrimary;
        public Color TextSecondary;
        public Color TextMuted;

        public Color InputBg;
        public Color InputBorder;

        public Color TrackBg;
        public Color ConsoleBg;
        public Color ConsoleFg;

        public Color StatusOkBg;
        public Color StatusOkFg;
        public Color StatusWarnBg;
        public Color StatusWarnFg;
        public Color StatusErrBg;
        public Color StatusErrFg;
        public Color StatusInfoBg;
        public Color StatusInfoFg;

        public Color DangerStart;
        public Color DangerEnd;
        public Color DangerText;

        public Color OrbPrimary;
        public Color OrbSecondary;
        public Color PetalFill;

        public static ThemePalette GetPalette(ThemeMode mode)
        {
            if (mode == ThemeMode.SakuraDark)
            {
                return new ThemePalette
                {
                    Mode = ThemeMode.SakuraDark,

                    CanvasTop = Color.FromRgb(0x16, 0x0E, 0x17),
                    CanvasMid = Color.FromRgb(0x1E, 0x13, 0x21),
                    CanvasBottom = Color.FromRgb(0x28, 0x18, 0x2B),

                    SidebarTop = Color.FromRgb(0x26, 0x18, 0x29),
                    SidebarBottom = Color.FromRgb(0x1B, 0x11, 0x1E),

                    CardTop = Color.FromRgb(0x34, 0x22, 0x37),
                    CardMid = Color.FromRgb(0x2B, 0x1B, 0x2E),
                    CardBottom = Color.FromRgb(0x22, 0x15, 0x25),

                    CardAltTop = Color.FromRgb(0x43, 0x28, 0x3F),
                    CardAltBottom = Color.FromRgb(0x2D, 0x1A, 0x2C),

                    CardBorderTopLeft = Color.FromRgb(0x6D, 0x45, 0x6E),
                    CardBorderBottomRight = Color.FromRgb(0x13, 0x09, 0x15),
                    CardInnerSheen = Color.FromArgb(0x1E, 0xF0, 0xB8, 0xCE),
                    CardInnerShade = Color.FromArgb(0x58, 0x08, 0x02, 0x0A),

                    ClayShadow = Color.FromRgb(0x05, 0x01, 0x08),
                    ClayShadowOpacity = 0.56,
                    ButtonShadow = Color.FromRgb(0x14, 0x06, 0x0E),
                    ButtonShadowOpacity = 0.45,

                    AccentStart = Color.FromRgb(0xB8, 0x5A, 0x7C),
                    AccentEnd = Color.FromRgb(0x94, 0x40, 0x61),
                    AccentHoverStart = Color.FromRgb(0xC6, 0x69, 0x8A),
                    AccentHoverEnd = Color.FromRgb(0xA2, 0x4B, 0x6D),
                    AccentText = Color.FromRgb(0xFB, 0xF0, 0xF4),

                    AccentSoftStart = Color.FromRgb(0x46, 0x26, 0x3E),
                    AccentSoftEnd = Color.FromRgb(0x34, 0x1B, 0x2E),
                    AccentSoftText = Color.FromRgb(0xF0, 0xB4, 0xCA),

                    NavActiveStart = Color.FromRgb(0xAE, 0x53, 0x75),
                    NavActiveEnd = Color.FromRgb(0x8B, 0x3B, 0x5A),
                    NavActiveText = Color.FromRgb(0xFB, 0xF0, 0xF4),
                    NavHoverBg = Color.FromArgb(0x28, 0xE2, 0x8A, 0xAD),

                    TextPrimary = Color.FromRgb(0xF4, 0xE6, 0xEC),
                    TextSecondary = Color.FromRgb(0xD2, 0xB2, 0xC2),
                    TextMuted = Color.FromRgb(0xA6, 0x82, 0x97),

                    InputBg = Color.FromRgb(0x1D, 0x12, 0x20),
                    InputBorder = Color.FromRgb(0x5A, 0x3A, 0x5C),

                    TrackBg = Color.FromRgb(0x1B, 0x10, 0x1E),
                    ConsoleBg = Color.FromRgb(0x12, 0x0A, 0x14),
                    ConsoleFg = Color.FromRgb(0xF4, 0xD8, 0xE4),

                    StatusOkBg = Color.FromRgb(0x19, 0x3C, 0x31),
                    StatusOkFg = Color.FromRgb(0x82, 0xEA, 0xC0),
                    StatusWarnBg = Color.FromRgb(0x42, 0x2D, 0x19),
                    StatusWarnFg = Color.FromRgb(0xF5, 0xC9, 0x84),
                    StatusErrBg = Color.FromRgb(0x48, 0x1E, 0x2D),
                    StatusErrFg = Color.FromRgb(0xF5, 0x9B, 0xB2),
                    StatusInfoBg = Color.FromRgb(0x36, 0x23, 0x4A),
                    StatusInfoFg = Color.FromRgb(0xD6, 0xB8, 0xFA),

                    DangerStart = Color.FromRgb(0xB3, 0x4B, 0x67),
                    DangerEnd = Color.FromRgb(0x8A, 0x33, 0x4C),
                    DangerText = Color.FromRgb(0xFB, 0xF0, 0xF4),

                    OrbPrimary = Color.FromArgb(0x1A, 0xC8, 0x6E, 0x94),
                    OrbSecondary = Color.FromArgb(0x16, 0xBC, 0x76, 0xDF),
                    PetalFill = Color.FromArgb(0x16, 0xD8, 0x8A, 0xAC)
                };
            }

            return new ThemePalette
            {
                Mode = ThemeMode.SakuraLight,

                CanvasTop = Color.FromRgb(0xFF, 0xF7, 0xFA),
                CanvasMid = Color.FromRgb(0xFD, 0xEA, 0xF2),
                CanvasBottom = Color.FromRgb(0xFA, 0xDC, 0xE9),

                SidebarTop = Color.FromRgb(0xFF, 0xFC, 0xFD),
                SidebarBottom = Color.FromRgb(0xFD, 0xEC, 0xF4),

                CardTop = Color.FromRgb(0xFF, 0xFF, 0xFF),
                CardMid = Color.FromRgb(0xFF, 0xF5, 0xF9),
                CardBottom = Color.FromRgb(0xFE, 0xE8, 0xF1),

                CardAltTop = Color.FromRgb(0xFF, 0xEF, 0xF5),
                CardAltBottom = Color.FromRgb(0xFB, 0xD7, 0xE6),

                CardBorderTopLeft = Color.FromRgb(0xFF, 0xFF, 0xFF),
                CardBorderBottomRight = Color.FromRgb(0xED, 0xB1, 0xC8),
                CardInnerSheen = Color.FromArgb(0xCC, 0xFF, 0xFF, 0xFF),
                CardInnerShade = Color.FromArgb(0x24, 0xBD, 0x5E, 0x86),

                ClayShadow = Color.FromRgb(0xCA, 0x78, 0x9C),
                ClayShadowOpacity = 0.25,
                ButtonShadow = Color.FromRgb(0xD8, 0x54, 0x88),
                ButtonShadowOpacity = 0.34,

                AccentStart = Color.FromRgb(0xEC, 0x52, 0x8B),
                AccentEnd = Color.FromRgb(0xC8, 0x2E, 0x67),
                AccentHoverStart = Color.FromRgb(0xF5, 0x68, 0x9E),
                AccentHoverEnd = Color.FromRgb(0xD6, 0x39, 0x73),
                AccentText = Color.FromRgb(0xFF, 0xFF, 0xFF),

                AccentSoftStart = Color.FromRgb(0xFF, 0xE0, 0xEC),
                AccentSoftEnd = Color.FromRgb(0xFB, 0xC5, 0xDB),
                AccentSoftText = Color.FromRgb(0x88, 0x1A, 0x46),

                NavActiveStart = Color.FromRgb(0xEC, 0x52, 0x8B),
                NavActiveEnd = Color.FromRgb(0xC9, 0x31, 0x69),
                NavActiveText = Color.FromRgb(0xFF, 0xFF, 0xFF),
                NavHoverBg = Color.FromArgb(0x4D, 0xFF, 0xCF, 0xE2),

                TextPrimary = Color.FromRgb(0x3B, 0x1B, 0x2B),
                TextSecondary = Color.FromRgb(0x6D, 0x45, 0x58),
                TextMuted = Color.FromRgb(0x8C, 0x61, 0x76),

                InputBg = Color.FromRgb(0xFF, 0xFB, 0xFD),
                InputBorder = Color.FromRgb(0xE8, 0xA8, 0xC2),

                TrackBg = Color.FromRgb(0xF7, 0xD8, 0xE6),
                ConsoleBg = Color.FromRgb(0x2B, 0x18, 0x26),
                ConsoleFg = Color.FromRgb(0xFD, 0xEA, 0xF2),

                StatusOkBg = Color.FromRgb(0xDA, 0xF5, 0xE9),
                StatusOkFg = Color.FromRgb(0x0E, 0x5D, 0x41),
                StatusWarnBg = Color.FromRgb(0xFF, 0xEE, 0xD4),
                StatusWarnFg = Color.FromRgb(0x8A, 0x46, 0x05),
                StatusErrBg = Color.FromRgb(0xFF, 0xDD, 0xE6),
                StatusErrFg = Color.FromRgb(0x9C, 0x18, 0x39),
                StatusInfoBg = Color.FromRgb(0xF2, 0xE5, 0xFF),
                StatusInfoFg = Color.FromRgb(0x5E, 0x2B, 0x8E),

                DangerStart = Color.FromRgb(0xE3, 0x44, 0x70),
                DangerEnd = Color.FromRgb(0xB9, 0x21, 0x4C),
                DangerText = Color.FromRgb(0xFF, 0xFF, 0xFF),

                OrbPrimary = Color.FromArgb(0x45, 0xFF, 0x99, 0xC2),
                OrbSecondary = Color.FromArgb(0x30, 0xF3, 0xB8, 0xFF),
                PetalFill = Color.FromArgb(0x38, 0xF4, 0x7C, 0xAE)
            };
        }

        public static double GetRelativeLuminance(Color c)
        {
            double r = SrgbChannel(c.R / 255.0);
            double g = SrgbChannel(c.G / 255.0);
            double b = SrgbChannel(c.B / 255.0);
            return (0.2126 * r) + (0.7152 * g) + (0.0722 * b);
        }

        public static double ComputeContrastRatio(Color a, Color b)
        {
            double l1 = GetRelativeLuminance(a);
            double l2 = GetRelativeLuminance(b);
            double hi = Math.Max(l1, l2);
            double lo = Math.Min(l1, l2);
            return (hi + 0.05) / (lo + 0.05);
        }

        private static double SrgbChannel(double value)
        {
            return value <= 0.03928
                ? (value / 12.92)
                : Math.Pow((value + 0.055) / 1.055, 2.4);
        }
    }

    public static class ThemeManager
    {
        private static readonly List<WeakReference> CardShadows = new List<WeakReference>();
        private static readonly List<WeakReference> AccentShadows = new List<WeakReference>();
        private static ThemeMode _activeMode = ThemeMode.SakuraLight;

        public static void RegisterCardShadow(DropShadowEffect effect)
        {
            if (effect != null)
            {
                ThemePalette p = ThemePalette.GetPalette(_activeMode);
                effect.Color = p.ClayShadow;
                effect.Opacity = p.ClayShadowOpacity;
                CardShadows.Add(new WeakReference(effect));
            }
        }

        public static void RegisterAccentShadow(DropShadowEffect effect)
        {
            if (effect != null)
            {
                ThemePalette p = ThemePalette.GetPalette(_activeMode);
                effect.Color = p.ButtonShadow;
                effect.Opacity = p.ButtonShadowOpacity;
                AccentShadows.Add(new WeakReference(effect));
            }
        }

        public static void ApplyTheme(ResourceDictionary resources, ThemeMode mode)
        {
            _activeMode = mode;
            if (resources == null)
            {
                return;
            }

            ThemePalette p = ThemePalette.GetPalette(mode);

            resources["CanvasBrush"] = MakeDiagonalBrush(p.CanvasTop, p.CanvasMid, p.CanvasBottom);
            resources["SidebarBrush"] = MakeDiagonalBrush(p.SidebarTop, p.SidebarBottom);
            resources["CardSurfaceBrush"] = MakeDiagonalBrush(p.CardTop, p.CardMid, p.CardBottom);
            resources["CardAltBrush"] = MakeDiagonalBrush(p.CardAltTop, p.CardAltBottom);
            resources["CardBorderBrush"] = MakeDiagonalBrush(p.CardBorderTopLeft, p.CardBorderBottomRight);
            resources["CardInnerSheenBrush"] = new SolidColorBrush(p.CardInnerSheen);
            resources["CardInnerShadeBrush"] = new SolidColorBrush(p.CardInnerShade);

            resources["AccentPrimaryBrush"] = MakeDiagonalBrush(p.AccentStart, p.AccentEnd);
            resources["AccentHoverBrush"] = MakeDiagonalBrush(p.AccentHoverStart, p.AccentHoverEnd);
            resources["AccentTextBrush"] = new SolidColorBrush(p.AccentText);
            resources["AccentSoftBrush"] = MakeDiagonalBrush(p.AccentSoftStart, p.AccentSoftEnd);
            resources["AccentSoftTextBrush"] = new SolidColorBrush(p.AccentSoftText);

            resources["NavActiveBrush"] = MakeDiagonalBrush(p.NavActiveStart, p.NavActiveEnd);
            resources["NavActiveTextBrush"] = new SolidColorBrush(p.NavActiveText);
            resources["NavHoverBrush"] = new SolidColorBrush(p.NavHoverBg);

            resources["DangerBrush"] = MakeDiagonalBrush(p.DangerStart, p.DangerEnd);
            resources["DangerTextBrush"] = new SolidColorBrush(p.DangerText);

            resources["TextPrimaryBrush"] = new SolidColorBrush(p.TextPrimary);
            resources["TextSecondaryBrush"] = new SolidColorBrush(p.TextSecondary);
            resources["TextMutedBrush"] = new SolidColorBrush(p.TextMuted);

            resources["InputBgBrush"] = new SolidColorBrush(p.InputBg);
            resources["InputBorderBrush"] = new SolidColorBrush(p.InputBorder);
            resources["TrackBgBrush"] = new SolidColorBrush(p.TrackBg);
            resources["ConsoleBgBrush"] = new SolidColorBrush(p.ConsoleBg);
            resources["ConsoleFgBrush"] = new SolidColorBrush(p.ConsoleFg);

            resources["StatusOkBgBrush"] = new SolidColorBrush(p.StatusOkBg);
            resources["StatusOkFgBrush"] = new SolidColorBrush(p.StatusOkFg);
            resources["StatusWarnBgBrush"] = new SolidColorBrush(p.StatusWarnBg);
            resources["StatusWarnFgBrush"] = new SolidColorBrush(p.StatusWarnFg);
            resources["StatusErrBgBrush"] = new SolidColorBrush(p.StatusErrBg);
            resources["StatusErrFgBrush"] = new SolidColorBrush(p.StatusErrFg);
            resources["StatusInfoBgBrush"] = new SolidColorBrush(p.StatusInfoBg);
            resources["StatusInfoFgBrush"] = new SolidColorBrush(p.StatusInfoFg);

            resources["OrbPrimaryBrush"] = MakeRadialOrbBrush(p.OrbPrimary);
            resources["OrbSecondaryBrush"] = MakeRadialOrbBrush(p.OrbSecondary);
            resources["PetalFillBrush"] = new SolidColorBrush(p.PetalFill);

            UpdateShadowList(CardShadows, p.ClayShadow, p.ClayShadowOpacity);
            UpdateShadowList(AccentShadows, p.ButtonShadow, p.ButtonShadowOpacity);
        }

        private static void UpdateShadowList(List<WeakReference> list, Color color, double opacity)
        {
            for (int i = list.Count - 1; i >= 0; i--)
            {
                DropShadowEffect effect = list[i].Target as DropShadowEffect;
                if (effect == null)
                {
                    list.RemoveAt(i);
                    continue;
                }
                effect.Color = color;
                effect.Opacity = opacity;
            }
        }

        private static LinearGradientBrush MakeDiagonalBrush(Color start, Color end)
        {
            LinearGradientBrush brush = new LinearGradientBrush(start, end, new Point(0, 0), new Point(1, 1));
            return brush;
        }

        private static LinearGradientBrush MakeDiagonalBrush(Color start, Color mid, Color end)
        {
            GradientStopCollection stops = new GradientStopCollection();
            stops.Add(new GradientStop(start, 0.0));
            stops.Add(new GradientStop(mid, 0.52));
            stops.Add(new GradientStop(end, 1.0));
            LinearGradientBrush brush = new LinearGradientBrush(stops, new Point(0, 0), new Point(1, 1));
            return brush;
        }

        private static RadialGradientBrush MakeRadialOrbBrush(Color center)
        {
            Color edge = Color.FromArgb(0, center.R, center.G, center.B);
            GradientStopCollection stops = new GradientStopCollection();
            stops.Add(new GradientStop(center, 0.0));
            stops.Add(new GradientStop(Color.FromArgb((byte)(center.A / 2), center.R, center.G, center.B), 0.45));
            stops.Add(new GradientStop(edge, 1.0));
            RadialGradientBrush brush = new RadialGradientBrush(stops);
            return brush;
        }
    }

    public sealed class GuiUserPreferences
    {
        public string Theme { get; set; }
        public string Language { get; set; }
        public bool DetailedCleanupLogs { get; set; }
    }

    public static class GuiSettingsStore
    {
        public static string GetSettingsPath()
        {
            string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            if (string.IsNullOrEmpty(localAppData))
            {
                return string.Empty;
            }
            return Path.Combine(Path.Combine(localAppData, "NetBoost"), "gui-settings.json");
        }

        public static GuiUserPreferences Load()
        {
            GuiUserPreferences prefs = new GuiUserPreferences();
            prefs.Theme = "SakuraLight";
            prefs.Language = "VI";
            prefs.DetailedCleanupLogs = false;

            try
            {
                string path = GetSettingsPath();
                if (!string.IsNullOrEmpty(path) && File.Exists(path))
                {
                    string json = File.ReadAllText(path, Encoding.UTF8);
                    JavaScriptSerializer serializer = new JavaScriptSerializer();
                    GuiUserPreferences loaded = serializer.Deserialize<GuiUserPreferences>(json);
                    if (loaded != null)
                    {
                        if (string.Equals(loaded.Theme, "SakuraDark", StringComparison.OrdinalIgnoreCase))
                        {
                            prefs.Theme = "SakuraDark";
                        }
                        if (string.Equals(loaded.Language, "EN", StringComparison.OrdinalIgnoreCase))
                        {
                            prefs.Language = "EN";
                        }
                        prefs.DetailedCleanupLogs = loaded.DetailedCleanupLogs;
                    }
                }
            }
            catch
            {
            }

            return prefs;
        }

        public static void Save(ThemeMode theme, UiLanguage lang, bool detailedCleanupLogs)
        {
            try
            {
                string path = GetSettingsPath();
                if (string.IsNullOrEmpty(path))
                {
                    return;
                }
                string dir = Path.GetDirectoryName(path);
                if (!Directory.Exists(dir))
                {
                    Directory.CreateDirectory(dir);
                }

                GuiUserPreferences prefs = new GuiUserPreferences();
                prefs.Theme = theme == ThemeMode.SakuraDark ? "SakuraDark" : "SakuraLight";
                prefs.Language = lang == UiLanguage.EN ? "EN" : "VI";
                prefs.DetailedCleanupLogs = detailedCleanupLogs;

                JavaScriptSerializer serializer = new JavaScriptSerializer();
                File.WriteAllText(path, serializer.Serialize(prefs), new UTF8Encoding(false));
            }
            catch
            {
            }
        }
    }
}
