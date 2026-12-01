using System;
using System.Diagnostics;
using System.Globalization;
using System.Text;
using System.Threading;

namespace NetBoost
{
    public sealed class ConsoleSpinner : IDisposable
    {
        private static readonly string[] UnicodeFrames = new string[]
        {
            "\u280B", "\u2819", "\u2839", "\u2838", "\u283C",
            "\u2834", "\u2826", "\u2827", "\u2807", "\u280F"
        };

        private static readonly string[] AsciiFrames = new string[]
        {
            "|", "/", "-", "\\"
        };

        private readonly object sync = new object();
        private readonly ManualResetEventSlim stopEvent = new ManualResetEventSlim(false);
        private readonly Stopwatch stopwatch = Stopwatch.StartNew();
        private readonly bool useUnicode;
        private readonly Thread worker;

        private string message;
        private int current;
        private int total;
        private int lastWidth;
        private int tick;
        private bool cursorHidden;
        private volatile bool stopped;

        public ConsoleSpinner(string initialMessage, bool useUnicode, int total = 0)
        {
            this.message = initialMessage ?? string.Empty;
            this.useUnicode = useUnicode;
            this.total = total > 0 ? total : 0;

            try
            {
                if (!Console.IsOutputRedirected)
                {
                    Console.CursorVisible = false;
                    cursorHidden = true;
                }
            }
            catch
            {
                cursorHidden = false;
            }

            worker = new Thread(RenderLoop);
            worker.IsBackground = true;
            worker.Name = "NetBoost.ConsoleSpinner";
            worker.Start();
        }

        public double ElapsedSeconds
        {
            get { return stopwatch.Elapsed.TotalSeconds; }
        }

        public static string FormatFrame(
            string message,
            int current,
            int total,
            double elapsedSeconds,
            int tick,
            bool useUnicode,
            int maxWidth)
        {
            int limit = maxWidth < 20 ? 20 : maxWidth;
            int safeTick = tick < 0 ? 0 : tick;
            string[] frames = useUnicode ? UnicodeFrames : AsciiFrames;
            string frame = frames[safeTick % frames.Length];

            string bar;
            if (total > 0)
            {
                int clamped = current < 0 ? 0 : (current > total ? total : current);
                const int barWidth = 12;
                int filled = (int)Math.Round(((double)clamped / total) * barWidth);
                if (filled < 0) filled = 0;
                if (filled > barWidth) filled = barWidth;
                int percent = (int)Math.Round(((double)clamped / total) * 100.0);
                if (percent < 0) percent = 0;
                if (percent > 100) percent = 100;

                char fillChar = useUnicode ? '\u2588' : '#';
                char emptyChar = useUnicode ? '\u2591' : '-';
                bar = string.Format(
                    CultureInfo.InvariantCulture,
                    "[{0}{1}] {2,3}%",
                    new string(fillChar, filled),
                    new string(emptyChar, barWidth - filled),
                    percent);
            }
            else
            {
                const int trackWidth = 10;
                const int pulseWidth = 3;
                int maxPos = trackWidth - pulseWidth;
                int period = maxPos * 2;
                int pos = period > 0 ? (safeTick % period) : 0;
                if (pos > maxPos) pos = period - pos;

                char trackChar = useUnicode ? '\u2500' : '-';
                char pulseChar = useUnicode ? '\u2501' : '=';
                var barBuilder = new StringBuilder(trackWidth + 2);
                barBuilder.Append('[');
                for (int i = 0; i < trackWidth; i++)
                {
                    barBuilder.Append((i >= pos && i < pos + pulseWidth) ? pulseChar : trackChar);
                }
                barBuilder.Append(']');
                bar = barBuilder.ToString();
            }

            double safeElapsed = elapsedSeconds < 0.0 ? 0.0 : elapsedSeconds;
            string suffix = " (" + safeElapsed.ToString("0.0", CultureInfo.InvariantCulture) + "s)";
            string prefix = "  " + frame + " " + bar + " ";

            string cleanMessage = SanitizeSingleLine(message);
            int budget = limit - prefix.Length - suffix.Length;
            if (budget <= 0)
            {
                string compact = "  " + frame + " " + cleanMessage + suffix;
                if (compact.Length > limit)
                {
                    int msgBudget = limit - 5 - suffix.Length;
                    string shortMsg = msgBudget >= 4
                        ? cleanMessage.Substring(0, msgBudget - 3) + "..."
                        : (msgBudget > 0 ? cleanMessage.Substring(0, Math.Min(msgBudget, cleanMessage.Length)) : string.Empty);
                    compact = "  " + frame + (shortMsg.Length > 0 ? " " + shortMsg : string.Empty) + suffix;
                    if (compact.Length > limit)
                    {
                        compact = compact.Substring(0, limit);
                    }
                }
                return compact;
            }

            if (cleanMessage.Length > budget)
            {
                cleanMessage = budget >= 4
                    ? cleanMessage.Substring(0, budget - 3) + "..."
                    : cleanMessage.Substring(0, budget);
            }

            string line = prefix + cleanMessage + suffix;
            if (line.Length > limit)
            {
                line = line.Substring(0, limit);
            }
            return line;
        }

        private static string SanitizeSingleLine(string text)
        {
            if (string.IsNullOrEmpty(text))
            {
                return string.Empty;
            }

            var sb = new StringBuilder(text.Length);
            bool lastSpace = false;
            for (int i = 0; i < text.Length; i++)
            {
                char ch = text[i];
                if (ch == '\r' || ch == '\n' || ch == '\t' || char.IsControl(ch))
                {
                    if (!lastSpace)
                    {
                        sb.Append(' ');
                        lastSpace = true;
                    }
                }
                else
                {
                    sb.Append(ch);
                    lastSpace = false;
                }
            }
            return sb.ToString().Trim();
        }

        public void Update(string newMessage)
        {
            lock (sync)
            {
                message = newMessage ?? string.Empty;
            }
        }

        public void UpdateProgress(int currentValue, int totalValue, string newMessage = null)
        {
            lock (sync)
            {
                current = currentValue;
                if (totalValue >= 0)
                {
                    total = totalValue;
                }
                if (newMessage != null)
                {
                    message = newMessage;
                }
            }
        }

        private void RenderLoop()
        {
            while (!stopped)
            {
                RenderOnce();
                try
                {
                    if (stopEvent.Wait(80))
                    {
                        break;
                    }
                }
                catch (ObjectDisposedException)
                {
                    break;
                }
            }
        }

        private void RenderOnce()
        {
            lock (sync)
            {
                if (stopped)
                {
                    return;
                }

                int maxWidth = 80;
                try
                {
                    if (Console.IsOutputRedirected)
                    {
                        return;
                    }
                    int bufferWidth = Console.BufferWidth;
                    if (bufferWidth > 1)
                    {
                        maxWidth = bufferWidth - 1;
                    }
                }
                catch
                {
                    return;
                }

                string line = FormatFrame(
                    message,
                    current,
                    total,
                    stopwatch.Elapsed.TotalSeconds,
                    tick,
                    useUnicode,
                    maxWidth);
                tick++;

                int padCount = lastWidth > line.Length ? (lastWidth - line.Length) : 0;
                lastWidth = line.Length;

                try
                {
                    ConsoleColor prev = Console.ForegroundColor;
                    Console.ForegroundColor = ConsoleColor.Cyan;
                    Console.Write("\r" + line + (padCount > 0 ? new string(' ', padCount) : string.Empty));
                    Console.ForegroundColor = prev;
                }
                catch
                {
                }
            }
        }

        public void Stop()
        {
            lock (sync)
            {
                if (stopped)
                {
                    return;
                }
                stopped = true;
            }

            try
            {
                stopEvent.Set();
            }
            catch (ObjectDisposedException)
            {
            }

            if (worker != null && worker.IsAlive && Thread.CurrentThread != worker)
            {
                try
                {
                    worker.Join(500);
                }
                catch
                {
                }
            }

            lock (sync)
            {
                if (lastWidth > 0)
                {
                    try
                    {
                        if (!Console.IsOutputRedirected)
                        {
                            Console.Write("\r" + new string(' ', lastWidth) + "\r");
                        }
                    }
                    catch
                    {
                    }
                    lastWidth = 0;
                }

                if (cursorHidden)
                {
                    try
                    {
                        Console.CursorVisible = true;
                    }
                    catch
                    {
                    }
                    cursorHidden = false;
                }
            }

            try
            {
                stopEvent.Dispose();
            }
            catch
            {
            }
        }

        public void Dispose()
        {
            Stop();
        }
    }
}
