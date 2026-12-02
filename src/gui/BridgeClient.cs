using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Security.Principal;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

namespace NetBoostGui
{
    public sealed class BridgeProgressInfo
    {
        public string Phase { get; set; }
        public int Percent { get; set; }
        public string Text { get; set; }
    }

    public sealed class BridgeResponse
    {
        public bool Ok { get; set; }
        public string ErrorCode { get; set; }
        public string Message { get; set; }
        public Dictionary<string, object> Data { get; set; }
        public bool Cancelled { get; set; }
    }

    public static class BridgeClient
    {
        private const string JsonPrefix = "__NETBOOST_GUI_JSON__:";
        private const string ProgressPrefix = "__NETBOOST_PROGRESS__:";

        public static string ResolveApplicationRoot()
        {
            string exeDir = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
            string candidate = exeDir;
            for (int depth = 0; depth < 3 && !string.IsNullOrEmpty(candidate); depth++)
            {
                if (File.Exists(Path.Combine(candidate, "src\\powershell\\NetBoost.GuiBridge.ps1")))
                {
                    return Path.GetFullPath(candidate);
                }
                candidate = Path.GetDirectoryName(candidate);
            }
            return Path.GetFullPath(exeDir);
        }

        public static bool IsAdministrator()
        {
            using (WindowsIdentity identity = WindowsIdentity.GetCurrent())
            {
                WindowsPrincipal principal = new WindowsPrincipal(identity);
                return principal.IsInRole(WindowsBuiltInRole.Administrator);
            }
        }

        public static string GetPowerShellExecutable()
        {
            string sys = Environment.GetFolderPath(Environment.SpecialFolder.System);
            return Path.Combine(sys, "WindowsPowerShell\\v1.0\\powershell.exe");
        }

        public static void LaunchTerminalCli(string applicationRoot, UiLanguage lang)
        {
            string coreScript = Path.Combine(applicationRoot, "src\\powershell\\NetBoost_Command_Center.ps1");
            if (!File.Exists(coreScript))
            {
                throw new FileNotFoundException("Core script was not found.", coreScript);
            }

            string args = string.Format(
                "-NoProfile -ExecutionPolicy Bypass -File \"{0}\" --lang {1}",
                coreScript,
                lang == UiLanguage.EN ? "en" : "vi");

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = GetPowerShellExecutable();
            psi.Arguments = args;
            psi.WorkingDirectory = applicationRoot;
            psi.UseShellExecute = true;
            psi.WindowStyle = ProcessWindowStyle.Normal;
            if (!IsAdministrator())
            {
                psi.Verb = "runas";
            }
            Process.Start(psi);
        }

        public static bool TryRelaunchElevated(string applicationRoot, ThemeMode theme, UiLanguage lang, string currentPage)
        {
            string exePath = Assembly.GetExecutingAssembly().Location;
            List<string> args = new List<string>();
            args.Add("--lang");
            args.Add(lang == UiLanguage.EN ? "en" : "vi");
            args.Add(theme == ThemeMode.SakuraDark ? "--dark" : "--light");
            if (!string.IsNullOrEmpty(currentPage))
            {
                args.Add("--page");
                args.Add(currentPage);
            }

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = exePath;
            psi.Arguments = string.Join(" ", args.ToArray());
            psi.WorkingDirectory = applicationRoot;
            psi.Verb = "runas";
            psi.UseShellExecute = true;

            try
            {
                Process.Start(psi);
                return true;
            }
            catch (System.ComponentModel.Win32Exception ex)
            {
                if (ex.NativeErrorCode == 1223)
                {
                    return false;
                }
                throw;
            }
        }

        public static Task<BridgeResponse> RunActionAsync(
            string applicationRoot,
            string action,
            UiLanguage lang,
            Dictionary<string, string> extraArgs,
            Action<string> onLogLine,
            Action<BridgeProgressInfo> onProgress,
            CancellationToken cancellationToken)
        {
            return Task.Run(delegate
            {
                return ExecuteBridgeSync(
                    applicationRoot,
                    action,
                    lang,
                    extraArgs,
                    onLogLine,
                    onProgress,
                    cancellationToken);
            }, cancellationToken);
        }

        private static BridgeResponse ExecuteBridgeSync(
            string applicationRoot,
            string action,
            UiLanguage lang,
            Dictionary<string, string> extraArgs,
            Action<string> onLogLine,
            Action<BridgeProgressInfo> onProgress,
            CancellationToken cancellationToken)
        {
            string bridgePath = Path.Combine(applicationRoot, "src\\powershell\\NetBoost.GuiBridge.ps1");
            if (!File.Exists(bridgePath))
            {
                return new BridgeResponse
                {
                    Ok = false,
                    ErrorCode = "ERROR",
                    Message = "NetBoost.GuiBridge.ps1 was not found: " + bridgePath
                };
            }

            List<string> argv = new List<string>();
            argv.Add("-NoProfile");
            argv.Add("-ExecutionPolicy");
            argv.Add("Bypass");
            argv.Add("-File");
            argv.Add(bridgePath);
            argv.Add("-Action");
            argv.Add(action);
            argv.Add("-Lang");
            argv.Add(lang == UiLanguage.EN ? "EN" : "VI");

            if (extraArgs != null)
            {
                foreach (KeyValuePair<string, string> kvp in extraArgs)
                {
                    if (kvp.Value == null)
                    {
                        argv.Add("-" + kvp.Key);
                    }
                    else
                    {
                        argv.Add("-" + kvp.Key);
                        argv.Add(kvp.Value);
                    }
                }
            }

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = GetPowerShellExecutable();
            psi.Arguments = BuildArgString(argv);
            psi.WorkingDirectory = applicationRoot;
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.RedirectStandardOutput = true;
            psi.RedirectStandardError = true;
            psi.StandardOutputEncoding = Encoding.UTF8;
            psi.StandardErrorEncoding = Encoding.UTF8;

            string finalJsonLine = null;
            List<string> stderrLines = new List<string>();
            JavaScriptSerializer serializer = new JavaScriptSerializer();
            serializer.MaxJsonLength = 8 * 1024 * 1024;

            using (Process proc = new Process())
            {
                proc.StartInfo = psi;
                ManualResetEventSlim outDone = new ManualResetEventSlim(false);
                ManualResetEventSlim errDone = new ManualResetEventSlim(false);

                proc.OutputDataReceived += delegate(object sender, DataReceivedEventArgs e)
                {
                    if (e.Data == null)
                    {
                        outDone.Set();
                        return;
                    }
                    string line = e.Data;
                    if (line.StartsWith(ProgressPrefix, StringComparison.Ordinal))
                    {
                        string json = line.Substring(ProgressPrefix.Length);
                        try
                        {
                            Dictionary<string, object> pMap = serializer.Deserialize<Dictionary<string, object>>(json);
                            if (pMap != null && onProgress != null)
                            {
                                BridgeProgressInfo info = new BridgeProgressInfo();
                                info.Phase = GetString(pMap, "phase");
                                info.Percent = GetInt(pMap, "percent");
                                info.Text = GetString(pMap, "text");
                                onProgress(info);
                            }
                        }
                        catch
                        {
                        }
                    }
                    else if (line.StartsWith(JsonPrefix, StringComparison.Ordinal))
                    {
                        finalJsonLine = line.Substring(JsonPrefix.Length);
                    }
                    else if (!string.IsNullOrWhiteSpace(line) && onLogLine != null)
                    {
                        onLogLine(line);
                    }
                };

                proc.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e)
                {
                    if (e.Data == null)
                    {
                        errDone.Set();
                        return;
                    }
                    if (!string.IsNullOrWhiteSpace(e.Data))
                    {
                        stderrLines.Add(e.Data);
                        if (onLogLine != null)
                        {
                            onLogLine("[STDERR] " + e.Data);
                        }
                    }
                };

                proc.Start();
                proc.BeginOutputReadLine();
                proc.BeginErrorReadLine();

                using (cancellationToken.Register(delegate
                {
                    try
                    {
                        if (!proc.HasExited)
                        {
                            proc.Kill();
                        }
                    }
                    catch
                    {
                    }
                }))
                {
                    proc.WaitForExit();
                }

                outDone.Wait(1500);
                errDone.Wait(1500);

                if (cancellationToken.IsCancellationRequested)
                {
                    return new BridgeResponse
                    {
                        Ok = false,
                        Cancelled = true,
                        ErrorCode = "CANCELLED",
                        Message = lang == UiLanguage.EN ? "Cancelled by user." : "Đã hủy theo yêu cầu."
                    };
                }

                if (!string.IsNullOrEmpty(finalJsonLine))
                {
                    Dictionary<string, object> parsed = serializer.Deserialize<Dictionary<string, object>>(finalJsonLine);
                    BridgeResponse resp = new BridgeResponse();
                    resp.Data = parsed;
                    resp.Ok = GetBool(parsed, "Ok");
                    resp.ErrorCode = GetString(parsed, "ErrorCode");
                    resp.Message = GetString(parsed, "Message");
                    return resp;
                }

                return new BridgeResponse
                {
                    Ok = proc.ExitCode == 0,
                    ErrorCode = proc.ExitCode == 0 ? string.Empty : "ERROR",
                    Message = stderrLines.Count > 0 ? string.Join(" ", stderrLines.ToArray()) : ("Process exited with code " + proc.ExitCode)
                };
            }
        }

        public static string GetString(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key) || dict[key] == null)
            {
                return string.Empty;
            }
            return Convert.ToString(dict[key]);
        }

        public static int GetInt(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key) || dict[key] == null)
            {
                return 0;
            }
            int result;
            if (int.TryParse(Convert.ToString(dict[key]), out result))
            {
                return result;
            }
            return 0;
        }

        public static double GetDouble(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key) || dict[key] == null)
            {
                return 0;
            }
            double result;
            if (double.TryParse(Convert.ToString(dict[key]), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out result))
            {
                return result;
            }
            return 0;
        }

        public static bool GetBool(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key) || dict[key] == null)
            {
                return false;
            }
            bool val;
            if (bool.TryParse(Convert.ToString(dict[key]), out val))
            {
                return val;
            }
            return false;
        }

        public static Dictionary<string, object> GetDict(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key))
            {
                return null;
            }
            return dict[key] as Dictionary<string, object>;
        }

        public static object[] GetArray(Dictionary<string, object> dict, string key)
        {
            if (dict == null || !dict.ContainsKey(key) || dict[key] == null)
            {
                return new object[0];
            }
            object[] arr = dict[key] as object[];
            if (arr != null)
            {
                return arr;
            }
            System.Collections.ArrayList list = dict[key] as System.Collections.ArrayList;
            if (list != null)
            {
                return list.ToArray();
            }
            return new object[0];
        }

        private static string BuildArgString(IEnumerable<string> args)
        {
            List<string> encoded = new List<string>();
            foreach (string arg in args)
            {
                encoded.Add(QuoteArg(arg));
            }
            return string.Join(" ", encoded.ToArray());
        }

        private static string QuoteArg(string arg)
        {
            if (arg == null)
            {
                arg = string.Empty;
            }
            bool needsQuotes = arg.Length == 0;
            for (int i = 0; i < arg.Length && !needsQuotes; i++)
            {
                needsQuotes = char.IsWhiteSpace(arg[i]) || arg[i] == '"';
            }
            if (!needsQuotes)
            {
                return arg;
            }
            StringBuilder sb = new StringBuilder(arg.Length + 2);
            sb.Append('"');
            int backslashes = 0;
            for (int i = 0; i < arg.Length; i++)
            {
                char ch = arg[i];
                if (ch == '\\')
                {
                    backslashes++;
                    continue;
                }
                if (ch == '"')
                {
                    sb.Append('\\', (backslashes * 2) + 1);
                    sb.Append('"');
                    backslashes = 0;
                    continue;
                }
                sb.Append('\\', backslashes);
                sb.Append(ch);
                backslashes = 0;
            }
            sb.Append('\\', backslashes * 2);
            sb.Append('"');
            return sb.ToString();
        }
    }
}
