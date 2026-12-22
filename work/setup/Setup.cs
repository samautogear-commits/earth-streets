// Earth Streets installer and uninstaller. Built by build_setup.ps1 with the C# compiler that comes with Windows.
// Installs for the current person only, so it never needs administrator rights.
// Setup options: /update <process id>   wait for the running game to close, install, start it again
//                /quiet                 no window; does not start the game
//                /dir "<folder>"        install somewhere else
//                /noshortcuts           leave out shortcuts and the entry in Windows' list of apps
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Earth Streets")]
[assembly: AssemblyProduct("Earth Streets")]
[assembly: AssemblyCompany("Developed by Sam Segal")]
[assembly: AssemblyCopyright("Developed by Sam Segal")]

static class Shared
{
    public const string Name = "Earth Streets";
    public const string GameFile = "Earth Streets.exe";
    public const string UninstallFile = "Uninstall.exe";
    public const string CreditsFile = "Credits.txt";
    public const string RegistryKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\EarthStreets";
    public static string StartMenuLink { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), Name + " 2028.lnk"); } }
    public static string DesktopLink { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), Name + " 2028.lnk"); } }
    public static bool Has(string[] args, string name) { return Array.FindIndex(args, delegate(string a) { return a.Equals(name, StringComparison.OrdinalIgnoreCase); }) >= 0; }
    public static string After(string[] args, string name)
    {
        int i = Array.FindIndex(args, delegate(string a) { return a.Equals(name, StringComparison.OrdinalIgnoreCase); });
        return i >= 0 && i + 1 < args.Length ? args[i + 1] : null;
    }
    public static void DeleteFile(string path) { if (File.Exists(path)) File.Delete(path); }
    public static string TargetOf(string link)
    {
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        object l = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, Activator.CreateInstance(t), new object[] { link });
        return l.GetType().InvokeMember("TargetPath", BindingFlags.GetProperty, null, l, null) as string;
    }
    public static void DeleteLink(string link, string game)
    {
        // Only a shortcut that opens this copy of the game.
        if (File.Exists(link) && string.Equals(TargetOf(link), game, StringComparison.OrdinalIgnoreCase)) File.Delete(link);
    }
}

#if UNINSTALL
static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        Application.EnableVisualStyles();
        bool quiet = Shared.Has(args, "/quiet");
        string folder = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
        string game = Path.Combine(folder, Shared.GameFile);
        if (!quiet && MessageBox.Show("Remove Earth Streets from this PC?\n\nYour saved game is kept, so you can carry on if you install it again.", Shared.Name, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return 1;
        try { Shared.DeleteFile(game); }
        catch (Exception)
        {
            if (!quiet) MessageBox.Show("Earth Streets is still running. Close the game, then try again.", Shared.Name, MessageBoxButtons.OK, MessageBoxIcon.Information);
            return 2;
        }
        try
        {
            Shared.DeleteFile(Path.Combine(folder, Shared.CreditsFile));
            bool registered = false;
            using (RegistryKey k = Registry.CurrentUser.OpenSubKey(Shared.RegistryKey))
                registered = k != null && string.Equals(k.GetValue("InstallLocation") as string, folder, StringComparison.OrdinalIgnoreCase);
            if (registered)
            {
                Shared.DeleteLink(Shared.StartMenuLink, game);
                Shared.DeleteLink(Shared.DesktopLink, game);
                Registry.CurrentUser.DeleteSubKeyTree(Shared.RegistryKey, false);
            }
        }
        catch (Exception e) { if (!quiet) MessageBox.Show("Some shortcuts could not be removed: " + e.Message, Shared.Name); }
        if (!quiet) MessageBox.Show("Earth Streets was removed. Your saved game is still here if you come back.", Shared.Name, MessageBoxButtons.OK, MessageBoxIcon.Information);
        // A program cannot delete itself while it runs. The folder only goes if nothing else is in it.
        string self = Assembly.GetExecutingAssembly().Location;
        ProcessStartInfo s = new ProcessStartInfo("cmd.exe", "/c ping 127.0.0.1 -n 3 >nul & del /q \"" + self + "\" & rd \"" + folder + "\"");
        s.CreateNoWindow = true;
        s.UseShellExecute = false;
        s.WorkingDirectory = Path.GetTempPath();
        Process.Start(s);
        return 0;
    }
}
#else
class Installer
{
    public string Folder;
    public bool Desktop = true;
    public bool Shortcuts = true;
    public Action<int, string> Report = delegate { };
    public string GamePath { get { return Path.Combine(Folder, Shared.GameFile); } }
    static Stream Part(string name) { return Assembly.GetExecutingAssembly().GetManifestResourceStream(name); }
    static string Text(string name) { using (StreamReader r = new StreamReader(Part(name))) return r.ReadToEnd().Trim(); }
    public static string Version { get { return Text("version"); } }
    public void Run()
    {
        Directory.CreateDirectory(Folder);
        long size = long.Parse(Text("size"));
        DriveInfo drive = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Folder)));
        if (drive.AvailableFreeSpace < size + 50000000) throw new IOException("There is not enough free space on drive " + drive.Name);
        string fresh = GamePath + ".new";
        try
        {
            string hash;
            using (SHA256 sha = SHA256.Create())
            {
                using (Stream input = new GZipStream(Part("game"), CompressionMode.Decompress))
                using (FileStream output = new FileStream(fresh, FileMode.Create))
                {
                    byte[] buffer = new byte[1 << 20];
                    long done = 0;
                    int n;
                    while ((n = input.Read(buffer, 0, buffer.Length)) > 0)
                    {
                        output.Write(buffer, 0, n);
                        sha.TransformBlock(buffer, 0, n, null, 0);
                        done += n;
                        Report((int)(done * 94 / size), "Installing the world");
                    }
                    sha.TransformFinalBlock(buffer, 0, 0);
                }
                hash = BitConverter.ToString(sha.Hash).Replace("-", "").ToLowerInvariant();
            }
            if (hash != Text("sha256")) throw new IOException("The installer is damaged. Please download it again.");
            Report(95, "Finishing");
            // The old version stays in place until the new one is complete.
            for (int i = 0; ; i++)
            {
                try { Shared.DeleteFile(GamePath); File.Move(fresh, GamePath); break; }
                catch (Exception e)
                {
                    if (!(e is IOException || e is UnauthorizedAccessException) || i >= 20) throw new IOException("Earth Streets is still running. Close the game, then try again.");
                    Thread.Sleep(250);
                }
            }
        }
        finally { if (File.Exists(fresh)) File.Delete(fresh); }
        Copy("uninstall", Shared.UninstallFile);
        Copy("credits", Shared.CreditsFile);
        if (Shortcuts)
        {
            Link(Shared.StartMenuLink);
            if (Desktop) Link(Shared.DesktopLink);
            using (RegistryKey k = Registry.CurrentUser.CreateSubKey(Shared.RegistryKey))
            {
                string remove = "\"" + Path.Combine(Folder, Shared.UninstallFile) + "\"";
                k.SetValue("DisplayName", "Earth Streets");
                k.SetValue("DisplayVersion", Version);
                k.SetValue("Publisher", "Sam Segal");
                k.SetValue("DisplayIcon", GamePath);
                k.SetValue("InstallLocation", Folder);
                k.SetValue("UninstallString", remove);
                k.SetValue("QuietUninstallString", remove + " /quiet");
                k.SetValue("URLInfoAbout", "https://github.com/samautogear-commits/earth-streets");
                k.SetValue("EstimatedSize", (int)(size / 1024), RegistryValueKind.DWord);
                k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
            }
        }
        Report(100, "Ready");
    }
    void Copy(string part, string name)
    {
        using (Stream s = Part(part))
        using (FileStream f = new FileStream(Path.Combine(Folder, name), FileMode.Create)) s.CopyTo(f);
    }
    void Link(string path)
    {
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        object shell = Activator.CreateInstance(t);
        object link = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { path });
        Type l = link.GetType();
        l.InvokeMember("TargetPath", BindingFlags.SetProperty, null, link, new object[] { GamePath });
        l.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, link, new object[] { Folder });
        l.InvokeMember("IconLocation", BindingFlags.SetProperty, null, link, new object[] { GamePath + ",0" });
        l.InvokeMember("Description", BindingFlags.SetProperty, null, link, new object[] { "Earth Streets - Developed by Sam Segal" });
        l.InvokeMember("Save", BindingFlags.InvokeMethod, null, link, null);
    }
    public static Image Picture() { return Image.FromStream(Part("picture")); }
}

class SetupWindow : Form
{
    static readonly Color Lime = Color.FromArgb(198, 240, 77);
    static readonly Color Ink = Color.FromArgb(14, 18, 23);
    readonly Installer job;
    readonly int waitFor;
    readonly Image picture = Installer.Picture();
    readonly Button main = new Button();
    readonly CheckBox desktop = new CheckBox();
    int percent = -1;
    string line = "";
    bool done, failed;
    public SetupWindow(Installer j, int pid)
    {
        job = j;
        waitFor = pid;
        Text = "Earth Streets Setup";
        ClientSize = new Size(820, 480);
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Ink;
        DoubleBuffered = true;
        Icon = Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location);
        main.SetBounds(610, 412, 180, 46);
        main.FlatStyle = FlatStyle.Flat;
        main.FlatAppearance.BorderSize = 0;
        main.BackColor = Lime;
        main.ForeColor = Ink;
        main.Font = new Font("Segoe UI", 13f, FontStyle.Bold);
        main.Text = pid > 0 ? "Updating" : "Install";
        main.Click += delegate { if (done) Play(); else Begin(); };
        Controls.Add(main);
        desktop.SetBounds(32, 424, 260, 24);
        desktop.Text = "Put a shortcut on the desktop";
        desktop.Checked = true;
        desktop.ForeColor = Color.White;
        desktop.BackColor = Ink;
        desktop.Font = new Font("Segoe UI", 10f);
        desktop.Visible = pid == 0;
        Controls.Add(desktop);
        AcceptButton = main;
        if (pid > 0) Shown += delegate { Begin(); };
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        g.DrawImage(picture, 0, 0, 820, 390);
        using (LinearGradientBrush b = new LinearGradientBrush(new Rectangle(0, 150, 820, 241), Color.FromArgb(0, Ink), Ink, 90f)) g.FillRectangle(b, 0, 151, 820, 240);
        using (Font big = new Font("Segoe UI", 38f, FontStyle.Bold))
        using (Font small = new Font("Segoe UI", 11f))
        using (Font year = new Font("Segoe UI Light", 38f))
        {
            g.DrawString("EARTH STREETS", big, Brushes.White, 22, 268);
            float w = g.MeasureString("EARTH STREETS", big).Width;
            using (SolidBrush l = new SolidBrush(Lime)) g.DrawString("2028", year, l, 14 + w, 268);
            g.DrawString("Developed by Sam Segal", small, Brushes.White, 32, 342);
            using (SolidBrush grey = new SolidBrush(Color.FromArgb(150, 162, 174)))
            {
                g.DrawString("Version " + Installer.Version, small, grey, 208, 342);
                if (line != "") g.DrawString(line, small, failed ? Brushes.Salmon : grey, new RectangleF(32, 408, 560, 50));
            }
        }
        if (percent >= 0 && !failed)
        {
            using (SolidBrush back = new SolidBrush(Color.FromArgb(40, 48, 57))) g.FillRectangle(back, 32, 388, 758, 6);
            using (SolidBrush front = new SolidBrush(Lime)) g.FillRectangle(front, 32, 388, 758 * percent / 100, 6);
        }
    }
    void Say(int p, string t)
    {
        if (IsDisposed) return;
        BeginInvoke((Action)delegate { percent = p; line = t; Invalidate(); });
    }
    void Begin()
    {
        main.Enabled = false;
        main.Text = waitFor > 0 ? "Updating" : "Installing";
        job.Desktop = desktop.Checked && waitFor == 0;
        desktop.Visible = false;
        failed = false;
        job.Report = Say;
        Say(0, waitFor > 0 ? "Waiting for the game to close" : "Starting");
        Thread t = new Thread(delegate()
        {
            string wrong = null;
            try
            {
                Program.WaitForGame(waitFor);
                job.Run();
            }
            catch (Exception e) { wrong = e.Message; }
            BeginInvoke((Action)delegate
            {
                main.Enabled = true;
                if (wrong != null)
                {
                    failed = true;
                    line = wrong;
                    main.Text = "Try again";
                }
                else
                {
                    done = true;
                    main.Text = "Play";
                    line = "Installed. Have fun out there.";
                    if (waitFor > 0) Play();
                }
                Invalidate();
            });
        });
        t.IsBackground = true;
        t.Start();
    }
    void Play()
    {
        ProcessStartInfo s = new ProcessStartInfo(job.GamePath);
        s.WorkingDirectory = job.Folder;
        s.UseShellExecute = true;
        Process.Start(s);
        Close();
    }
}

static class Program
{
    public static void WaitForGame(int pid)
    {
        // The game saves and closes itself. It is never forced to stop.
        if (pid <= 0) return;
        try { using (Process p = Process.GetProcessById(pid)) if (!p.WaitForExit(60000)) throw new IOException("Earth Streets is still running. Close the game, then try again."); }
        catch (ArgumentException) { }
    }
    [STAThread]
    static int Main(string[] args)
    {
        Installer job = new Installer();
        job.Folder = Shared.After(args, "/dir");
        if (job.Folder == null)
        {
            // An update goes where the game already is.
            using (RegistryKey k = Registry.CurrentUser.OpenSubKey(Shared.RegistryKey)) if (k != null) job.Folder = k.GetValue("InstallLocation") as string;
            if (string.IsNullOrEmpty(job.Folder)) job.Folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", Shared.Name);
        }
        job.Shortcuts = !Shared.Has(args, "/noshortcuts");
        int pid = 0;
        int.TryParse(Shared.After(args, "/update") ?? "", out pid);
        if (Shared.Has(args, "/quiet"))
        {
            try { WaitForGame(pid); job.Desktop = false; job.Run(); return 0; }
            catch (Exception e) { Console.Error.WriteLine(e.Message); return 1; }
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new SetupWindow(job, pid));
        return 0;
    }
}
#endif
