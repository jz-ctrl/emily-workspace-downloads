using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Windows.Forms;

namespace EmilyWorkspaceLauncher
{
    internal static class Program
    {
        private const string ResourceName = "EMILY_PAYLOAD_ZIP";
        private const string ExpectedSha256 = "b7c223bad4470fceaf6df01742d23cd7068c3716b5d99a0c37e0dab62c01c6da";

        [STAThread]
        private static int Main(string[] args)
        {
            bool verifyOnly = false;
            string passthroughArgs = "";

            foreach (string arg in args)
            {
                if (string.Equals(arg, "--verify-only", StringComparison.OrdinalIgnoreCase))
                {
                    verifyOnly = true;
                }
                else
                {
                    passthroughArgs += " " + QuoteArg(arg);
                }
            }

            string workRoot = Path.Combine(
                Path.GetTempPath(),
                "EMILY-Workspace-2026.12.16.22-" + Guid.NewGuid().ToString("N"));
            string zipPath = Path.Combine(workRoot, "EMILY-Workspace-Update-2026.12.16.22.zip");
            string extractDir = Path.Combine(workRoot, "payload");

            try
            {
                Directory.CreateDirectory(extractDir);

                Stream resourceStream = Assembly.GetExecutingAssembly().GetManifestResourceStream(ResourceName);
                if (resourceStream == null)
                {
                    return Fail("Embedded payload resource EMILY_PAYLOAD_ZIP was not found in the installer.", verifyOnly, 2);
                }

                using (resourceStream)
                using (FileStream fs = File.Create(zipPath))
                {
                    resourceStream.CopyTo(fs);
                }

                string actualSha = ComputeSha256Hex(zipPath);
                if (!string.Equals(actualSha, ExpectedSha256, StringComparison.OrdinalIgnoreCase))
                {
                    return Fail("Payload SHA-256 mismatch. Expected " + ExpectedSha256 + " but got " + actualSha + ".", verifyOnly, 3);
                }

                ZipFile.ExtractToDirectory(zipPath, extractDir);

                string installerScript = Path.Combine(extractDir, "Install-EMILY.ps1");
                string versionFile = Path.Combine(extractDir, "VERSION.txt");
                if (!File.Exists(installerScript) || !File.Exists(versionFile))
                {
                    return Fail("Extracted payload is missing Install-EMILY.ps1 or VERSION.txt.", verifyOnly, 4);
                }

                if (verifyOnly)
                {
                    Console.WriteLine("OK: 2026.12.16.22 payload verified (" + actualSha + ").");
                    return 0;
                }

                string arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + installerScript + "\"" + passthroughArgs;
                var psi = new ProcessStartInfo
                {
                    FileName = "powershell.exe",
                    Arguments = arguments,
                    WorkingDirectory = extractDir,
                    UseShellExecute = false
                };

                using (Process proc = Process.Start(psi))
                {
                    if (proc == null)
                    {
                        return Fail("Failed to start powershell.exe to run Install-EMILY.ps1.", verifyOnly, 5);
                    }
                    proc.WaitForExit();
                    if (proc.ExitCode != 0)
                    {
                        return Fail("Install-EMILY.ps1 exited with code " + proc.ExitCode + ".", verifyOnly, proc.ExitCode);
                    }
                    return 0;
                }
            }
            catch (Exception ex)
            {
                return Fail("EMILY Workspace installer failed: " + ex.Message, verifyOnly, 1);
            }
            finally
            {
                if (verifyOnly)
                {
                    try { Directory.Delete(workRoot, true); } catch { }
                }
            }
        }

        private static int Fail(string message, bool verifyOnly, int exitCode)
        {
            Console.Error.WriteLine(message);
            if (!verifyOnly)
            {
                MessageBox.Show(
                    message,
                    "EMILY Workspace Installer Error",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
            }
            return exitCode;
        }

        private static string ComputeSha256Hex(string filePath)
        {
            using (var sha = SHA256.Create())
            using (FileStream stream = File.OpenRead(filePath))
            {
                byte[] hash = sha.ComputeHash(stream);
                return BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant();
            }
        }

        private static string QuoteArg(string arg)
        {
            if (string.IsNullOrEmpty(arg))
            {
                return "\"\"";
            }
            return "\"" + arg.Replace("\"", "\\\"") + "\"";
        }
    }
}