using System.Diagnostics;
using System.Reflection;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace SkiSuisse;

static class Program
{
    [STAThread]
    static void Main()
    {
        Application.SetHighDpiMode(HighDpiMode.PerMonitorV2);
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new MainForm());
    }
}

/// <summary>
/// Main window: the map (MapLibre) runs in WebView2, the Edge engine installed with Windows.
/// The app files are embedded in the exe and served on a local https address,
/// which never leaves the computer.
/// </summary>
sealed class MainForm : Form
{
    const string Origin = "https://skisuisse.localhost/";

    readonly WebView2 web = new() { Dock = DockStyle.Fill };
    readonly Assembly assembly = Assembly.GetExecutingAssembly();
    readonly Dictionary<string, string> files = new(StringComparer.OrdinalIgnoreCase);

    public MainForm()
    {
        Text = "Ski Suisse";
        Icon = Icon.ExtractAssociatedIcon(Environment.ProcessPath ?? Application.ExecutablePath);
        StartPosition = FormStartPosition.CenterScreen;
        Size = new Size(1280, 820);
        MinimumSize = new Size(760, 520);
        BackColor = Color.FromArgb(205, 216, 227);
        web.DefaultBackgroundColor = BackColor;
        Controls.Add(web);

        // Embedded names: "web/fonts\Open Sans Semibold\0-255.pbf" → "fonts/Open Sans Semibold/0-255.pbf"
        foreach (var name in assembly.GetManifestResourceNames())
            if (name.StartsWith("web/"))
                files[name[4..].Replace('\\', '/')] = name;

        Load += async (_, _) => await StartAsync();
    }

    async Task StartAsync()
    {
        CoreWebView2Environment env;
        try
        {
            var dataDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "SkiSuisse");
            env = await CoreWebView2Environment.CreateAsync(null, dataDir);
            await web.EnsureCoreWebView2Async(env);
        }
        catch (WebView2RuntimeNotFoundException)
        {
            var go = MessageBox.Show(this,
                "Ski Suisse a besoin de « Microsoft Edge WebView2 », un composant gratuit de Windows.\n\nOuvrir la page de téléchargement ?",
                "Composant manquant", MessageBoxButtons.YesNo, MessageBoxIcon.Information);
            if (go == DialogResult.Yes) OpenExternal("https://developer.microsoft.com/microsoft-edge/webview2/");
            Close();
            return;
        }

        var core = web.CoreWebView2;
        core.Settings.IsStatusBarEnabled = false;
        core.Settings.AreDefaultContextMenusEnabled = false; // right-click is used to tilt the map
        core.Settings.IsZoomControlEnabled = false;          // Ctrl + scroll wheel: no page zoom
        core.Settings.AreBrowserAcceleratorKeysEnabled = false;
        core.Settings.AreDevToolsEnabled = false;
        core.Settings.IsGeneralAutofillEnabled = false;
        core.Settings.IsPasswordAutosaveEnabled = false;

        core.AddWebResourceRequestedFilter(Origin + "*", CoreWebView2WebResourceContext.All);
        core.WebResourceRequested += (_, e) =>
        {
            var path = Uri.UnescapeDataString(new Uri(e.Request.Uri).AbsolutePath).TrimStart('/');
            if (path.Length == 0) path = "index.html";
            var stream = files.TryGetValue(path, out var name) ? assembly.GetManifestResourceStream(name) : null;
            e.Response = stream is null
                ? env.CreateWebResourceResponse(null, 404, "Not Found", "")
                : env.CreateWebResourceResponse(stream, 200, "OK",
                    $"Content-Type: {Mime(path)}\r\nContent-Length: {stream.Length}\r\nCache-Control: no-cache");
        };

        // External links (resort website…): in the browser, not in the app
        core.NewWindowRequested += (_, e) => { e.Handled = true; OpenExternal(e.Uri); };
        core.NavigationStarting += (_, e) =>
        {
            if (e.Uri.StartsWith(Origin, StringComparison.OrdinalIgnoreCase)) return;
            e.Cancel = true;
            OpenExternal(e.Uri);
        };

        core.Navigate(Origin + "index.html");
    }

    static void OpenExternal(string uri)
    {
        // Web pages open in the browser; mailto: (feedback button) opens the mail app
        if (!Uri.TryCreate(uri, UriKind.Absolute, out var u) || (u.Scheme != "https" && u.Scheme != "http" && u.Scheme != "mailto")) return;
        try { Process.Start(new ProcessStartInfo(u.AbsoluteUri) { UseShellExecute = true }); }
        catch { /* no default browser: ignore */ }
    }

    static string Mime(string path) => Path.GetExtension(path).ToLowerInvariant() switch
    {
        ".html" => "text/html; charset=utf-8",
        ".js" => "application/javascript; charset=utf-8",
        ".css" => "text/css; charset=utf-8",
        ".json" => "application/json; charset=utf-8",
        ".png" => "image/png",
        ".svg" => "image/svg+xml",
        _ => "application/octet-stream",
    };
}
