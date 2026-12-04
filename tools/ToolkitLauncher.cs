// ToolkitLauncher.cs — минимальный нативный WinExe-лаунчер без чёрного окна консоли.
// Исходный код открыт; пересобирается встроенным компилятором .NET: tools\build-launcher.ps1.
using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Windows.Forms;

internal static class ToolkitLauncher {
    [STAThread]
    private static int Main(string[] args) {
        string root = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
        string script = Path.Combine(root, "op16.ps1");
        if (!File.Exists(script)) {
            MessageBox.Show(
                "Не найден файл op16.ps1 рядом с лаунчером:\n" + script,
                "Android Global & Debloat Toolkit",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            return 1;
        }

        string psExe = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.System),
            @"WindowsPowerShell\v1.0\powershell.exe"
        );
        if (!File.Exists(psExe)) psExe = "powershell.exe";

        bool isCli = args.Length > 0 && !string.Equals(args[0], "gui", StringComparison.OrdinalIgnoreCase);
        var sb = new StringBuilder();
        sb.Append("-NoProfile ");
        if (!isCli) sb.Append("-STA -WindowStyle Hidden ");
        sb.Append("-ExecutionPolicy Bypass -File \"");
        sb.Append(script.Replace("\"", "\\\""));
        sb.Append('"');

        if (args.Length == 0) {
            sb.Append(" gui");
        } else {
            foreach (string a in args) {
                sb.Append(" \"");
                sb.Append(a.Replace("\"", "\\\""));
                sb.Append('"');
            }
        }

        var psi = new ProcessStartInfo {
            FileName = psExe,
            Arguments = sb.ToString(),
            WorkingDirectory = root,
            UseShellExecute = false,
            CreateNoWindow = !isCli
        };

        try {
            using (var proc = Process.Start(psi)) {
                if (proc == null) return 1;
                if (isCli) {
                    proc.WaitForExit();
                    return proc.ExitCode;
                }
                return 0;
            }
        } catch (Exception ex) {
            MessageBox.Show(
                "Не удалось запустить PowerShell:\n" + ex.Message,
                "Android Global & Debloat Toolkit",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            return 1;
        }
    }
}
