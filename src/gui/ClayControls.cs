using System;
using System.IO;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Shell;

namespace NetBoostGui
{
    public enum ClayButtonKind
    {
        Primary,
        Soft,
        Ghost,
        Danger
    }

    public static class Icons
    {
        public const string Dashboard = "M3,13H11V3H3V13M3,21H11V15H3V21M13,21H21V11H13V21M13,3V9H21V3H13Z";
        public const string Network = "M12,2A10,10 0 0,0 2,12A10,10 0 0,0 12,22A10,10 0 0,0 22,12A10,10 0 0,0 12,2M11,19.93C7.05,19.44 4,16.08 4,12C4,11.38 4.08,10.79 4.21,10.21L9,15V16A2,2 0 0,0 11,18M17.9,17.39C17.64,16.58 16.9,16 16,16H15V13A1,1 0 0,0 14,12H8V10H10A1,1 0 0,0 11,9V7H13A2,2 0 0,0 15,5V4.59C17.93,5.78 20,8.65 20,12C20,14.08 19.2,15.97 17.9,17.39Z";
        public const string Cleanup = "M19.36,2.72L20.78,4.14L15.06,9.85C16.13,11.39 16.28,13.24 15.38,14.44L9.06,8.12C10.26,7.22 12.11,7.37 13.65,8.44L19.36,2.72M5.93,17.57C3.92,15.56 2.69,13.16 2.35,10.92L7.23,8.83L14.67,16.27L12.58,21.15C10.34,20.81 7.94,19.58 5.93,17.57Z";
        public const string Throttle = "M12,2C6.48,2 2,6.48 2,12C2,15.69 4,18.92 7,20.66V18.31C5.19,16.86 4,14.57 4,12C4,7.59 7.59,4 12,4C16.41,4 20,7.59 20,12C20,14.57 18.81,16.86 17,18.31V20.66C20,18.92 22,15.69 22,12C22,6.48 17.52,2 12,2M12,6A6,6 0 0,0 6,12C6,13.79 6.78,15.4 8.03,16.5L9.45,15.08C8.55,14.34 8,13.23 8,12A4,4 0 0,1 12,8A4,4 0 0,1 16,12C16,13.23 15.45,14.34 14.55,15.08L15.97,16.5C17.22,15.4 18,13.79 18,12A6,6 0 0,0 12,6M12,10A2,2 0 0,0 10,12A2,2 0 0,0 12,14A2,2 0 0,0 14,12A2,2 0 0,0 12,10Z";
        public const string Cs2 = "M7,6H17A6,6 0 0,1 23,12A6,6 0 0,1 17,18C15.22,18 13.63,17.23 12.53,16H11.47C10.37,17.23 8.78,18 7,18A6,6 0 0,1 1,12A6,6 0 0,1 7,6M6,9V11H4V13H6V15H8V13H10V11H8V9H6M15.5,12A1.5,1.5 0 0,0 14,13.5A1.5,1.5 0 0,0 15.5,15A1.5,1.5 0 0,0 17,13.5A1.5,1.5 0 0,0 15.5,12M18.5,9A1.5,1.5 0 0,0 17,10.5A1.5,1.5 0 0,0 18.5,12A1.5,1.5 0 0,0 20,10.5A1.5,1.5 0 0,0 18.5,9Z";
        public const string Tools = "M22.7,19L13.6,9.9C14.5,7.6 14,4.9 12.1,3C10.1,1 7.1,0.6 4.7,1.7L9,6L6,9L1.6,4.7C0.4,7.1 0.9,10.1 2.9,12.1C4.8,14 7.5,14.5 9.8,13.6L18.9,22.7C19.3,23.1 19.9,23.1 20.3,22.7L22.6,20.4C23.1,20 23.1,19.3 22.7,19Z";
        public const string Sun = "M12,7A5,5 0 0,1 17,12A5,5 0 0,1 12,17A5,5 0 0,1 7,12A5,5 0 0,1 12,7M12,9A3,3 0 0,0 9,12A3,3 0 0,0 12,15A3,3 0 0,0 15,12A3,3 0 0,0 12,9M12,2L14.39,5.42C13.65,5.15 12.84,5 12,5C11.16,5 10.35,5.15 9.61,5.42L12,2M3.34,7L7.5,6.65C6.9,7.16 6.36,7.78 5.94,8.5C5.5,9.24 5.25,10 5.11,10.79L3.34,7M3.36,17L5.12,13.23C5.26,14 5.53,14.78 5.95,15.5C6.37,16.24 6.91,16.86 7.5,17.37L3.36,17M20.65,7L18.88,10.79C18.74,10 18.47,9.23 18.05,8.5C17.63,7.78 17.1,7.15 16.5,6.64L20.65,7M20.64,17L16.5,17.36C17.09,16.85 17.62,16.22 18.04,15.5C18.46,14.77 18.73,14 18.87,13.21L20.64,17M12,22L9.59,18.56C10.33,18.83 11.14,19 12,19C12.82,19 13.63,18.83 14.37,18.56L12,22Z";
        public const string Moon = "M17.75,4.09L15.22,6.03L16.13,9.09L13.5,7.28L10.87,9.09L11.78,6.03L9.25,4.09L12.44,4L13.5,1L14.56,4L17.75,4.09M21.25,11L19.61,12.25L20.2,14.23L18.5,13.06L16.8,14.23L17.39,12.25L15.75,11L17.81,10.95L18.5,9L19.19,10.95L21.25,11M18.97,15.95C19.8,15.87 20.69,17.05 20.16,17.8C19.84,18.25 19.5,18.67 19.08,19.07C15.17,23 8.84,23 4.94,19.07C1.03,15.17 1.03,8.83 4.94,4.93C5.34,4.53 5.76,4.17 6.21,3.85C6.96,3.32 8.14,4.21 8.06,5.04C7.79,7.9 8.75,10.87 10.95,13.06C13.14,15.26 16.1,16.22 18.97,15.95Z";
        public const string Terminal = "M20,19V7H4V19H20M20,3A2,2 0 0,1 22,5V19A2,2 0 0,1 20,21H4A2,2 0 0,1 2,19V5C2,3.89 2.9,3 4,3H20M13,17V15H18V17H13M9.58,13L5.57,9H8.4L11.7,12.3C12.09,12.69 12.09,13.33 11.7,13.72L8.42,17H5.59L9.58,13Z";
        public const string Refresh = "M17.65,6.35C16.2,4.9 14.21,4 12,4A8,8 0 0,0 4,12A8,8 0 0,0 12,20C15.73,20 18.84,17.45 19.73,14H17.65C16.83,16.33 14.61,18 12,18A6,6 0 0,1 6,12A6,6 0 0,1 12,6C13.66,6 15.14,6.69 16.22,7.78L13,11H20V4L17.65,6.35Z";
        public const string Shield = "M12,1L3,5V11C3,16.55 6.84,21.74 12,23C17.16,21.74 21,16.55 21,11V5L12,1M12,7C13.4,7 14.8,8.1 14.8,9.5V11C15.4,11 16,11.6 16,12.3V15.8C16,16.4 15.4,17 14.7,17H9.2C8.6,17 8,16.4 8,15.7V12.2C8,11.6 8.6,11 9.2,11V9.5C9.2,8.1 10.6,7 12,7M12,8.2C11.2,8.2 10.5,8.7 10.5,9.5V11H13.5V9.5C13.5,8.7 12.8,8.2 12,8.2Z";
        public const string Check = "M9,16.17L4.83,12L3.41,13.41L9,19L21,7L19.59,5.59L9,16.17Z";
        public const string Warning = "M13,14H11V10H13M13,18H11V16H13M1,21H23L12,2L1,21Z";
        public const string Play = "M8,5.14V19.14L19,12.14L8,5.14Z";
        public const string Restore = "M13,3A9,9 0 0,0 4,12H1L4.89,15.89L4.96,16.03L9,12H6A7,7 0 0,1 13,5A7,7 0 0,1 20,12A7,7 0 0,1 13,19C11.07,19 9.32,18.21 8.06,16.94L6.64,18.36C8.27,20 10.5,21 13,21A9,9 0 0,0 22,12A9,9 0 0,0 13,3Z";
        public const string Folder = "M10,4H4C2.89,4 2,4.89 2,6V18A2,2 0 0,0 4,20H20A2,2 0 0,0 22,18V8C22,6.89 21.1,6 20,6H12L10,4Z";
        public const string Log = "M14,2H6A2,2 0 0,0 4,4V20A2,2 0 0,0 6,22H18A2,2 0 0,0 20,20V8L14,2M18,20H6V4H13V9H18V20M8,12V14H16V12H8M8,16V18H13V16H8Z";
        public const string Close = "M19,6.41L17.59,5L12,10.59L6.41,5L5,6.41L10.59,12L5,17.59L6.41,19L12,13.41L17.59,19L19,17.59L13.41,12L19,6.41Z";
        public const string Minimize = "M19,13H5V11H19V13Z";
        public const string Maximize = "M4,4H20V20H4V4M6,8V18H18V8H6Z";
        // Stylized 5-petal cherry blossom silhouette
        public const string SakuraBlossom = "M50,4 C59,16 58,31 50,45 C42,31 41,16 50,4 Z M96,36 C86,49 71,52 54,48 C64,36 79,31 96,36 Z M79,90 C64,85 55,72 52,53 C68,58 78,72 79,90 Z M21,90 C22,72 32,58 48,53 C45,72 36,85 21,90 Z M4,36 C21,31 36,36 46,48 C29,52 14,49 4,36 Z";
    }

    public static class ClayControls
    {
        public static BitmapImage LoadMascotBitmap(string applicationRoot)
        {
            try
            {
                Assembly asm = Assembly.GetExecutingAssembly();
                using (Stream resStream = asm.GetManifestResourceStream("netboost-mochi-cat.png"))
                {
                    if (resStream != null)
                    {
                        BitmapImage img = new BitmapImage();
                        img.BeginInit();
                        img.CacheOption = BitmapCacheOption.OnLoad;
                        img.StreamSource = resStream;
                        img.EndInit();
                        img.Freeze();
                        return img;
                    }
                }
            }
            catch
            {
            }

            if (!string.IsNullOrEmpty(applicationRoot))
            {
                string diskPath = System.IO.Path.Combine(applicationRoot, "assets\\brand\\netboost-mochi-cat.png");
                if (File.Exists(diskPath))
                {
                    BitmapImage img = new BitmapImage();
                    img.BeginInit();
                    img.CacheOption = BitmapCacheOption.OnLoad;
                    img.UriSource = new Uri(diskPath, UriKind.Absolute);
                    img.EndInit();
                    img.Freeze();
                    return img;
                }
            }
            return null;
        }

        public static UIElement MakeIcon(string pathData, double size, string brushResourceKey)
        {
            System.Windows.Shapes.Path path = new System.Windows.Shapes.Path();
            path.Data = Geometry.Parse(pathData);
            path.Stretch = Stretch.Uniform;
            path.Width = size;
            path.Height = size;
            path.SnapsToDevicePixels = false;
            path.SetResourceReference(Shape.FillProperty, brushResourceKey);
            return path;
        }

        public static Border CreateClayCard(
            UIElement content,
            double cornerRadius,
            Thickness padding,
            bool altSurface,
            bool withShadow)
        {
            Border outer = new Border();
            outer.CornerRadius = new CornerRadius(cornerRadius);
            outer.BorderThickness = new Thickness(2);
            outer.SetResourceReference(Border.BackgroundProperty, altSurface ? "CardAltBrush" : "CardSurfaceBrush");
            outer.SetResourceReference(Border.BorderBrushProperty, "CardBorderBrush");
            outer.SnapsToDevicePixels = true;

            if (withShadow)
            {
                DropShadowEffect shadow = new DropShadowEffect();
                shadow.BlurRadius = 24;
                shadow.ShadowDepth = 8;
                shadow.Direction = 305;
                shadow.Color = Color.FromRgb(0xCA, 0x78, 0x9C);
                shadow.Opacity = 0.25;
                ThemeManager.RegisterCardShadow(shadow);
                outer.Effect = shadow;
            }

            Border innerRim = new Border();
            innerRim.CornerRadius = new CornerRadius(Math.Max(2, cornerRadius - 2));
            innerRim.BorderThickness = new Thickness(1.2, 1.2, 0, 0);
            innerRim.SetResourceReference(Border.BorderBrushProperty, "CardInnerSheenBrush");
            innerRim.Padding = padding;
            innerRim.Child = content;

            outer.Child = innerRim;
            return outer;
        }

        public static Button CreateClayButton(
            string text,
            string iconPath,
            ClayButtonKind kind,
            RoutedEventHandler onClick,
            double cornerRadius,
            Thickness padding)
        {
            Button btn = new Button();
            btn.Cursor = Cursors.Hand;
            btn.FocusVisualStyle = null;
            btn.RenderTransformOrigin = new Point(0.5, 0.5);
            ScaleTransform scale = new ScaleTransform(1.0, 1.0);
            btn.RenderTransform = scale;

            string bgKey = "CardSurfaceBrush";
            string fgKey = "TextPrimaryBrush";
            string borderKey = "CardBorderBrush";
            bool isAccent = false;

            switch (kind)
            {
                case ClayButtonKind.Primary:
                    bgKey = "AccentPrimaryBrush";
                    fgKey = "AccentTextBrush";
                    borderKey = "CardInnerSheenBrush";
                    isAccent = true;
                    break;
                case ClayButtonKind.Soft:
                    bgKey = "AccentSoftBrush";
                    fgKey = "AccentSoftTextBrush";
                    borderKey = "CardBorderBrush";
                    break;
                case ClayButtonKind.Danger:
                    bgKey = "DangerBrush";
                    fgKey = "DangerTextBrush";
                    borderKey = "CardInnerSheenBrush";
                    isAccent = true;
                    break;
                default:
                    bgKey = "CardSurfaceBrush";
                    fgKey = "TextPrimaryBrush";
                    borderKey = "CardBorderBrush";
                    break;
            }

            ControlTemplate template = new ControlTemplate(typeof(Button));
            FrameworkElementFactory borderFactory = new FrameworkElementFactory(typeof(Border));
            borderFactory.Name = "Chrome";
            borderFactory.SetValue(Border.CornerRadiusProperty, new CornerRadius(cornerRadius));
            borderFactory.SetValue(Border.BorderThicknessProperty, new Thickness(1.5));
            borderFactory.SetValue(Border.PaddingProperty, padding);
            borderFactory.SetResourceReference(Border.BackgroundProperty, bgKey);
            borderFactory.SetResourceReference(Border.BorderBrushProperty, borderKey);

            FrameworkElementFactory presenter = new FrameworkElementFactory(typeof(ContentPresenter));
            presenter.SetValue(ContentPresenter.HorizontalAlignmentProperty, HorizontalAlignment.Center);
            presenter.SetValue(ContentPresenter.VerticalAlignmentProperty, VerticalAlignment.Center);
            borderFactory.AppendChild(presenter);

            template.VisualTree = borderFactory;
            btn.Template = template;

            StackPanel contentPanel = new StackPanel();
            contentPanel.Orientation = Orientation.Horizontal;
            contentPanel.VerticalAlignment = VerticalAlignment.Center;

            if (!string.IsNullOrEmpty(iconPath))
            {
                UIElement icon = MakeIcon(iconPath, string.IsNullOrEmpty(text) ? 15 : 14, fgKey);
                if (!string.IsNullOrEmpty(text))
                {
                    FrameworkElement fe = icon as FrameworkElement;
                    if (fe != null)
                    {
                        fe.Margin = new Thickness(0, 0, 8, 0);
                        fe.VerticalAlignment = VerticalAlignment.Center;
                    }
                }
                contentPanel.Children.Add(icon);
            }

            if (!string.IsNullOrEmpty(text))
            {
                TextBlock label = new TextBlock();
                label.Text = text;
                label.FontSize = 13;
                label.FontWeight = FontWeights.SemiBold;
                label.VerticalAlignment = VerticalAlignment.Center;
                label.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
                contentPanel.Children.Add(label);
            }

            btn.Content = contentPanel;

            DropShadowEffect shadow = new DropShadowEffect();
            shadow.BlurRadius = isAccent ? 18 : 12;
            shadow.ShadowDepth = isAccent ? 5 : 4;
            shadow.Direction = 305;
            shadow.Color = isAccent ? Color.FromRgb(0xD8, 0x54, 0x88) : Color.FromRgb(0xCA, 0x78, 0x9C);
            shadow.Opacity = isAccent ? 0.34 : 0.20;
            if (isAccent)
            {
                ThemeManager.RegisterAccentShadow(shadow);
            }
            else
            {
                ThemeManager.RegisterCardShadow(shadow);
            }
            btn.Effect = shadow;

            btn.MouseEnter += delegate
            {
                AnimateScale(scale, 1.026, 120);
            };
            btn.MouseLeave += delegate
            {
                AnimateScale(scale, 1.0, 140);
            };
            btn.PreviewMouseLeftButtonDown += delegate
            {
                AnimateScale(scale, 0.962, 70);
            };
            btn.PreviewMouseLeftButtonUp += delegate
            {
                AnimateScale(scale, btn.IsMouseOver ? 1.026 : 1.0, 110);
            };
            btn.IsEnabledChanged += delegate
            {
                btn.Opacity = btn.IsEnabled ? 1.0 : 0.45;
            };

            if (onClick != null)
            {
                btn.Click += onClick;
            }

            return btn;
        }

        public static Border CreateBadge(string text, string bgKey, string fgKey)
        {
            Border badge = new Border();
            badge.CornerRadius = new CornerRadius(12);
            badge.Padding = new Thickness(10, 4, 10, 4);
            badge.SetResourceReference(Border.BackgroundProperty, bgKey);
            badge.VerticalAlignment = VerticalAlignment.Center;

            TextBlock tb = new TextBlock();
            tb.Text = text;
            tb.FontSize = 11.5;
            tb.FontWeight = FontWeights.Bold;
            tb.SetResourceReference(TextBlock.ForegroundProperty, fgKey);
            badge.Child = tb;
            return badge;
        }

        public static UIElement CreateSakuraBackdrop()
        {
            Grid layer = new Grid();
            layer.IsHitTestVisible = false;
            layer.ClipToBounds = true;

            Ellipse orbTopRight = new Ellipse();
            orbTopRight.Width = 460;
            orbTopRight.Height = 460;
            orbTopRight.HorizontalAlignment = HorizontalAlignment.Right;
            orbTopRight.VerticalAlignment = VerticalAlignment.Top;
            orbTopRight.Margin = new Thickness(0, -140, -120, 0);
            orbTopRight.SetResourceReference(Shape.FillProperty, "OrbPrimaryBrush");
            layer.Children.Add(orbTopRight);

            Ellipse orbBottomLeft = new Ellipse();
            orbBottomLeft.Width = 420;
            orbBottomLeft.Height = 420;
            orbBottomLeft.HorizontalAlignment = HorizontalAlignment.Left;
            orbBottomLeft.VerticalAlignment = VerticalAlignment.Bottom;
            orbBottomLeft.Margin = new Thickness(-80, 0, 0, -140);
            orbBottomLeft.SetResourceReference(Shape.FillProperty, "OrbSecondaryBrush");
            layer.Children.Add(orbBottomLeft);

            System.Windows.Shapes.Path blossomTop = new System.Windows.Shapes.Path();
            blossomTop.Data = Geometry.Parse(Icons.SakuraBlossom);
            blossomTop.Stretch = Stretch.Uniform;
            blossomTop.Width = 170;
            blossomTop.Height = 170;
            blossomTop.HorizontalAlignment = HorizontalAlignment.Right;
            blossomTop.VerticalAlignment = VerticalAlignment.Top;
            blossomTop.Margin = new Thickness(0, 18, 22, 0);
            blossomTop.RenderTransform = new RotateTransform(14, 85, 85);
            blossomTop.SetResourceReference(Shape.FillProperty, "PetalFillBrush");
            layer.Children.Add(blossomTop);

            System.Windows.Shapes.Path blossomBottom = new System.Windows.Shapes.Path();
            blossomBottom.Data = Geometry.Parse(Icons.SakuraBlossom);
            blossomBottom.Stretch = Stretch.Uniform;
            blossomBottom.Width = 110;
            blossomBottom.Height = 110;
            blossomBottom.HorizontalAlignment = HorizontalAlignment.Right;
            blossomBottom.VerticalAlignment = VerticalAlignment.Bottom;
            blossomBottom.Margin = new Thickness(0, 0, 38, 24);
            blossomBottom.RenderTransform = new RotateTransform(-22, 55, 55);
            blossomBottom.SetResourceReference(Shape.FillProperty, "PetalFillBrush");
            layer.Children.Add(blossomBottom);

            return layer;
        }

        public static bool IsConfirmationTokenValid(string requiredToken, string actualInput)
        {
            if (string.IsNullOrEmpty(requiredToken))
            {
                return true;
            }
            if (actualInput == null)
            {
                return false;
            }
            return string.Equals(actualInput.Trim(), requiredToken, StringComparison.Ordinal);
        }

        public static bool ShowClayConfirmDialog(
            Window owner,
            ThemeMode theme,
            UiLanguage lang,
            string title,
            string body,
            string confirmText,
            string requiredToken,
            bool isDanger)
        {
            UiStrings s = UiStrings.Get(lang);
            Window dialog = new Window();
            dialog.Width = 490;
            dialog.SizeToContent = SizeToContent.Height;
            dialog.WindowStyle = WindowStyle.None;
            dialog.AllowsTransparency = true;
            dialog.Background = Brushes.Transparent;
            dialog.ShowInTaskbar = false;
            dialog.ResizeMode = ResizeMode.NoResize;
            if (owner != null)
            {
                dialog.Owner = owner;
                dialog.WindowStartupLocation = WindowStartupLocation.CenterOwner;
            }
            else
            {
                dialog.WindowStartupLocation = WindowStartupLocation.CenterScreen;
            }

            WindowChrome chrome = new WindowChrome();
            chrome.CaptionHeight = 0;
            chrome.GlassFrameThickness = new Thickness(0);
            chrome.CornerRadius = new CornerRadius(26);
            WindowChrome.SetWindowChrome(dialog, chrome);

            ThemeManager.ApplyTheme(dialog.Resources, theme);

            StackPanel rootStack = new StackPanel();

            StackPanel headerRow = new StackPanel();
            headerRow.Orientation = Orientation.Horizontal;
            headerRow.Margin = new Thickness(0, 0, 0, 10);

            Border iconPill = new Border();
            iconPill.Width = 36;
            iconPill.Height = 36;
            iconPill.CornerRadius = new CornerRadius(14);
            iconPill.Margin = new Thickness(0, 0, 12, 0);
            iconPill.SetResourceReference(Border.BackgroundProperty, isDanger ? "StatusErrBgBrush" : "AccentSoftBrush");
            iconPill.Child = MakeIcon(
                isDanger ? Icons.Warning : Icons.Shield,
                18,
                isDanger ? "StatusErrFgBrush" : "AccentSoftTextBrush");
            headerRow.Children.Add(iconPill);

            TextBlock titleTb = new TextBlock();
            titleTb.Text = title;
            titleTb.FontSize = 17;
            titleTb.FontWeight = FontWeights.Bold;
            titleTb.VerticalAlignment = VerticalAlignment.Center;
            titleTb.TextWrapping = TextWrapping.Wrap;
            titleTb.SetResourceReference(TextBlock.ForegroundProperty, "TextPrimaryBrush");
            headerRow.Children.Add(titleTb);
            rootStack.Children.Add(headerRow);

            TextBlock bodyTb = new TextBlock();
            bodyTb.Text = body;
            bodyTb.FontSize = 13;
            bodyTb.TextWrapping = TextWrapping.Wrap;
            bodyTb.LineHeight = 20;
            bodyTb.Margin = new Thickness(0, 0, 0, 16);
            bodyTb.SetResourceReference(TextBlock.ForegroundProperty, "TextSecondaryBrush");
            rootStack.Children.Add(bodyTb);

            TextBox tokenBox = null;
            if (!string.IsNullOrEmpty(requiredToken))
            {
                TextBlock promptTb = new TextBlock();
                promptTb.Text = string.Format(s.ModalTypePromptFmt, requiredToken);
                promptTb.FontSize = 12.5;
                promptTb.FontWeight = FontWeights.SemiBold;
                promptTb.Margin = new Thickness(0, 0, 0, 8);
                promptTb.SetResourceReference(TextBlock.ForegroundProperty, isDanger ? "StatusErrFgBrush" : "AccentSoftTextBrush");
                rootStack.Children.Add(promptTb);

                Border inputBorder = new Border();
                inputBorder.CornerRadius = new CornerRadius(14);
                inputBorder.BorderThickness = new Thickness(1.5);
                inputBorder.Padding = new Thickness(10, 6, 10, 6);
                inputBorder.Margin = new Thickness(0, 0, 0, 18);
                inputBorder.SetResourceReference(Border.BackgroundProperty, "InputBgBrush");
                inputBorder.SetResourceReference(Border.BorderBrushProperty, "InputBorderBrush");

                tokenBox = new TextBox();
                tokenBox.BorderThickness = new Thickness(0);
                tokenBox.Background = Brushes.Transparent;
                tokenBox.FontSize = 14;
                tokenBox.FontWeight = FontWeights.Bold;
                tokenBox.SetResourceReference(TextBox.ForegroundProperty, "TextPrimaryBrush");
                tokenBox.SetResourceReference(TextBox.CaretBrushProperty, "TextPrimaryBrush");
                inputBorder.Child = tokenBox;
                rootStack.Children.Add(inputBorder);
            }

            StackPanel btnRow = new StackPanel();
            btnRow.Orientation = Orientation.Horizontal;
            btnRow.HorizontalAlignment = HorizontalAlignment.Right;

            Button cancelBtn = CreateClayButton(
                s.ModalCancel,
                null,
                ClayButtonKind.Soft,
                delegate { dialog.DialogResult = false; dialog.Close(); },
                14,
                new Thickness(16, 9, 16, 9));
            cancelBtn.Margin = new Thickness(0, 0, 10, 0);
            btnRow.Children.Add(cancelBtn);

            Button okBtn = CreateClayButton(
                string.IsNullOrEmpty(confirmText) ? s.ModalConfirm : confirmText,
                Icons.Check,
                isDanger ? ClayButtonKind.Danger : ClayButtonKind.Primary,
                delegate { dialog.DialogResult = true; dialog.Close(); },
                14,
                new Thickness(18, 9, 18, 9));

            if (tokenBox != null)
            {
                okBtn.IsEnabled = false;
                tokenBox.TextChanged += delegate
                {
                    okBtn.IsEnabled = IsConfirmationTokenValid(requiredToken, tokenBox.Text);
                };
            }

            btnRow.Children.Add(okBtn);
            rootStack.Children.Add(btnRow);

            Border outerShell = CreateClayCard(rootStack, 26, new Thickness(24, 22, 24, 22), false, true);
            outerShell.Margin = new Thickness(16);
            outerShell.MouseLeftButtonDown += delegate(object sender, MouseButtonEventArgs e)
            {
                if (e.ButtonState == MouseButtonState.Pressed && !(e.OriginalSource is TextBox))
                {
                    try { dialog.DragMove(); } catch { }
                }
            };
            dialog.Content = outerShell;

            if (tokenBox != null)
            {
                dialog.Loaded += delegate { tokenBox.Focus(); };
            }

            bool? res = dialog.ShowDialog();
            return res.HasValue && res.Value;
        }

        private static void AnimateScale(ScaleTransform target, double toValue, int durationMs)
        {
            DoubleAnimation anim = new DoubleAnimation(toValue, TimeSpan.FromMilliseconds(durationMs));
            CubicEase ease = new CubicEase();
            ease.EasingMode = EasingMode.EaseOut;
            anim.EasingFunction = ease;
            target.BeginAnimation(ScaleTransform.ScaleXProperty, anim);
            target.BeginAnimation(ScaleTransform.ScaleYProperty, anim);
        }
    }
}
