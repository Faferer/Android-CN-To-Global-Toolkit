# theme.ps1 - палитры интерфейса и настройки окна.

$script:DpiScale = 1.0

function Get-DpiScale {
    try {
        $g = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
        $dpi = $g.DpiX
        $g.Dispose()
        if ($dpi -gt 0) { return [Math]::Round($dpi / 96.0, 2) }
    } catch { }
    return 1.0
}

function S {
    param([double]$Value)
    return [int][Math]::Round($Value * $script:DpiScale)
}

try {
    if (-not ('Op16Dwm' -as [type])) {
        Add-Type -ReferencedAssemblies 'System.Windows.Forms', 'System.Drawing' -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class Op16Dwm {
    [DllImport("dwmapi.dll")]
    public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)]
    public static extern int SetWindowTheme(IntPtr hWnd, string pszSubAppName, string pszSubIdList);
}

public class Op16ComboWindow : NativeWindow {
    private readonly ComboBox _cb;
    public Color BorderColor = Color.Gray;
    public Color FillColor = Color.Black;
    public Color ArrowColor = Color.White;

    public Op16ComboWindow(ComboBox cb) {
        _cb = cb;
        if (cb.IsHandleCreated) AssignHandle(cb.Handle);
        cb.HandleCreated += (s, e) => { if (!Handle.Equals(_cb.Handle)) AssignHandle(_cb.Handle); };
        cb.HandleDestroyed += (s, e) => ReleaseHandle();
    }

    protected override void WndProc(ref Message m) {
        base.WndProc(ref m);
        if (m.Msg == 0x000F || m.Msg == 0x0317) { // WM_PAINT or WM_PRINT
            try {
                using (var g = Graphics.FromHwnd(_cb.Handle)) {
                    int w = _cb.Width;
                    int h = _cb.Height;
                    if (w < 4 || h < 4) return;
                    using (var innerPen = new Pen(FillColor, 2)) {
                        g.DrawRectangle(innerPen, 1, 1, w - 3, h - 3);
                    }
                    int btnW = Math.Max(18, SystemInformation.VerticalScrollBarWidth);
                    var btnRect = new Rectangle(w - btnW - 1, 1, btnW, h - 2);
                    using (var brush = new SolidBrush(FillColor)) {
                        g.FillRectangle(brush, btnRect);
                    }
                    int cx = btnRect.Left + btnRect.Width / 2;
                    int cy = btnRect.Top + btnRect.Height / 2;
                    var pts = new Point[] {
                        new Point(cx - 4, cy - 2),
                        new Point(cx + 4, cy - 2),
                        new Point(cx, cy + 3)
                    };
                    g.SmoothingMode = SmoothingMode.AntiAlias;
                    using (var arrowBrush = new SolidBrush(ArrowColor)) {
                        g.FillPolygon(arrowBrush, pts);
                    }
                    g.SmoothingMode = SmoothingMode.Default;
                    using (var borderPen = new Pen(BorderColor, 1)) {
                        g.DrawRectangle(borderPen, 0, 0, w - 1, h - 1);
                    }
                }
            } catch { }
        }
    }
}
'@
    }
} catch { }

function Set-DarkTitleBar {
    param($Form, [bool]$Dark)
    if (-not $Form) { return }
    try {
        $value = if ($Dark) { 1 } else { 0 }
        foreach ($attr in @(20, 19)) {
            try {
                [void][Op16Dwm]::DwmSetWindowAttribute($Form.Handle, $attr, [ref]$value, 4)
                break
            } catch { }
        }
    } catch { }
}

function Set-DarkControlTheme {
    param($Control, [bool]$Dark, [string]$Mode = 'Explorer')
    if (-not $Control) { return }
    $themeName = if ($Mode -eq 'CFD') {
        if ($Dark) { 'DarkMode_CFD' } else { 'CFD' }
    } else {
        if ($Dark) { 'DarkMode_Explorer' } else { 'Explorer' }
    }
    try {
        if ($Control.IsHandleCreated) {
            [void][Op16Dwm]::SetWindowTheme($Control.Handle, $themeName, $null)
        }
    } catch { }
}

function Get-SettingsFile {
    return (Join-Path $script:DataDir 'settings.json')
}

function Get-UiSetting {
    param([string]$Name, $Default = $null)
    $file = Get-SettingsFile
    if (-not (Test-Path -LiteralPath $file)) { return $Default }
    try {
        $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($j.PSObject.Properties[$Name]) { return $j.$Name }
    } catch { }
    return $Default
}

function Set-UiSetting {
    param([string]$Name, $Value)
    $file = Get-SettingsFile
    $obj = [ordered]@{}
    if (Test-Path -LiteralPath $file) {
        try {
            $j = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($p in $j.PSObject.Properties) { $obj[$p.Name] = $p.Value }
        } catch { }
    }
    $obj[$Name] = $Value
    try { ($obj | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $file -Encoding UTF8 } catch { }
}

function Get-Theme {
    param([string]$Name)
    if ($Name -eq 'dark') {
        return [pscustomobject]@{
            Name          = 'dark'
            Back          = [Drawing.Color]::FromArgb(24, 26, 28)
            Panel         = [Drawing.Color]::FromArgb(32, 35, 38)
            PanelAlt      = [Drawing.Color]::FromArgb(38, 42, 46)
            Text          = [Drawing.Color]::FromArgb(232, 236, 234)
            TextDim       = [Drawing.Color]::FromArgb(160, 170, 166)
            Header        = [Drawing.Color]::FromArgb(18, 40, 36)
            HeaderText    = [Drawing.Color]::White
            HeaderSub     = [Drawing.Color]::FromArgb(150, 180, 170)
            Accent        = [Drawing.Color]::FromArgb(48, 160, 126)
            AccentHover   = [Drawing.Color]::FromArgb(38, 132, 104)
            Border        = [Drawing.Color]::FromArgb(60, 66, 70)
            GridLine      = [Drawing.Color]::FromArgb(52, 58, 62)
            GridHeader    = [Drawing.Color]::FromArgb(40, 46, 50)
            GridHeaderText = [Drawing.Color]::FromArgb(210, 220, 216)
            GridAlt       = [Drawing.Color]::FromArgb(29, 32, 35)
            Selection     = [Drawing.Color]::FromArgb(30, 74, 62)
            SelectionText = [Drawing.Color]::FromArgb(235, 245, 240)
            Ok            = [Drawing.Color]::FromArgb(46, 160, 110)
            Warn          = [Drawing.Color]::FromArgb(190, 140, 40)
            Bad           = [Drawing.Color]::FromArgb(190, 70, 60)
            Info          = [Drawing.Color]::FromArgb(60, 130, 180)
            Muted         = [Drawing.Color]::FromArgb(122, 132, 127)
        }
    }
    return [pscustomobject]@{
        Name          = 'light'
        Back          = [Drawing.Color]::FromArgb(243, 246, 244)
        Panel         = [Drawing.Color]::White
        PanelAlt      = [Drawing.Color]::FromArgb(249, 251, 250)
        Text          = [Drawing.Color]::FromArgb(36, 56, 48)
        TextDim       = [Drawing.Color]::FromArgb(96, 116, 106)
        Header        = [Drawing.Color]::FromArgb(22, 48, 43)
        HeaderText    = [Drawing.Color]::White
        HeaderSub     = [Drawing.Color]::FromArgb(169, 196, 186)
        Accent        = [Drawing.Color]::FromArgb(30, 107, 87)
        AccentHover   = [Drawing.Color]::FromArgb(24, 88, 71)
        Border        = [Drawing.Color]::FromArgb(206, 218, 212)
        GridLine      = [Drawing.Color]::FromArgb(228, 235, 231)
        GridHeader    = [Drawing.Color]::FromArgb(236, 242, 238)
        GridHeaderText = [Drawing.Color]::FromArgb(32, 58, 50)
        GridAlt       = [Drawing.Color]::FromArgb(249, 251, 250)
        Selection     = [Drawing.Color]::FromArgb(210, 231, 220)
        SelectionText = [Drawing.Color]::FromArgb(20, 40, 34)
        Ok            = [Drawing.Color]::FromArgb(30, 107, 87)
        Warn          = [Drawing.Color]::FromArgb(158, 106, 28)
        Bad           = [Drawing.Color]::FromArgb(176, 58, 46)
        Info          = [Drawing.Color]::FromArgb(38, 106, 158)
        Muted         = [Drawing.Color]::FromArgb(122, 132, 127)
    }
}
