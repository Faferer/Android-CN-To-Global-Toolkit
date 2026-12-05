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
    [DllImport("uxtheme.dll", EntryPoint = "#133")]
    public static extern bool AllowDarkModeForWindow(IntPtr hWnd, bool allow);
    [DllImport("uxtheme.dll", EntryPoint = "#135")]
    public static extern int SetPreferredAppMode(int appMode);
    [DllImport("uxtheme.dll", EntryPoint = "#136")]
    public static extern void FlushMenuThemes();
    [DllImport("user32.dll")]
    public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")]
    public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint nFlags);
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
    public static extern int AddFontResourceEx(string name, uint fl, IntPtr pdv);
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

public class Op16DarkScrollOverlay : Control {
    [StructLayout(LayoutKind.Sequential)]
    private struct SCROLLINFO {
        public uint cbSize;
        public uint fMask;
        public int nMin;
        public int nMax;
        public uint nPage;
        public int nPos;
        public int nTrackPos;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct POINT {
        public int X;
        public int Y;
    }

    [DllImport("user32.dll")]
    private static extern bool GetScrollInfo(IntPtr hwnd, int nBar, ref SCROLLINFO lpsi);
    [DllImport("user32.dll")]
    private static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")]
    private static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, ref POINT pt);

    private readonly Control _target;
    private readonly Panel _clip;
    private readonly System.Windows.Forms.Timer _syncTimer;
    public bool DarkMode = false;
    public Color TrackColor = Color.FromArgb(28, 31, 34);
    public Color ThumbColor = Color.FromArgb(72, 80, 88);
    public Color ThumbHoverColor = Color.FromArgb(100, 112, 122);

    private int _min, _max, _page, _pos;
    private bool _hover, _drag;
    private int _dragOffsetY;
    private bool _clipActive;

    public Op16DarkScrollOverlay(Control target, Panel clip) {
        _target = target;
        _clip = clip;
        Dock = DockStyle.Right;
        Width = 10;
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint, true);
        Visible = false;
        Cursor = Cursors.Arrow;
        _syncTimer = new System.Windows.Forms.Timer { Interval = 100 };
        _syncTimer.Tick += (s, e) => Sync();
        _target.Disposed += (s, e) => { try { _syncTimer.Stop(); _syncTimer.Dispose(); Dispose(); } catch { } };
        _clip.Layout += (s, e) => LayoutTarget();
        _clip.SizeChanged += (s, e) => LayoutTarget();
        _target.MouseWheel += (s, e) => BeginInvoke((Action)Sync);
        _syncTimer.Start();
    }

    private void LayoutTarget() {
        if (IsDisposed || _target.IsDisposed || _clip.IsDisposed) return;
        int extra = (DarkMode && _clipActive) ? SystemInformation.VerticalScrollBarWidth : 0;
        int w = Math.Max(10, _clip.ClientSize.Width + extra);
        int h = Math.Max(10, _clip.ClientSize.Height);
        if (_target.Left != 0 || _target.Top != 0 || _target.Width != w || _target.Height != h) {
            _target.SetBounds(0, 0, w, h);
        }
    }

    private VScrollBar FindDgvVScroll() {
        var dgv = _target as DataGridView;
        if (dgv == null) return null;
        foreach (Control c in dgv.Controls) {
            var vs = c as VScrollBar;
            if (vs != null) return vs;
        }
        return null;
    }

    public void Sync() {
        if (IsDisposed || _target.IsDisposed || _clip.IsDisposed) return;
        if (!DarkMode || !_clip.Visible || !_target.IsHandleCreated || Parent == null) {
            if (_clipActive) { _clipActive = false; LayoutTarget(); }
            if (Visible) Visible = false;
            return;
        }
        try {
            int min = 0, max = 0, page = 0, pos = 0;
            bool hasScroll = false;

            var dgv = _target as DataGridView;
            if (dgv != null) {
                var vs = FindDgvVScroll();
                if (vs != null && vs.Visible && vs.Maximum > vs.Minimum) {
                    min = vs.Minimum; max = vs.Maximum; page = vs.LargeChange; pos = vs.Value;
                    hasScroll = true;
                }
            } else {
                var si = new SCROLLINFO { cbSize = (uint)Marshal.SizeOf(typeof(SCROLLINFO)), fMask = 0x17 };
                bool hasInfo = GetScrollInfo(_target.Handle, 1, ref si);
                if (hasInfo && si.nPage > 0 && si.nPage <= (uint)(si.nMax - si.nMin)) {
                    min = si.nMin; max = si.nMax; page = (int)si.nPage; pos = si.nPos;
                    hasScroll = true;
                } else {
                    var sc = _target as ScrollableControl;
                    if (sc != null && sc.VerticalScroll.Visible && sc.VerticalScroll.Maximum > sc.VerticalScroll.Minimum) {
                        min = sc.VerticalScroll.Minimum; max = sc.VerticalScroll.Maximum;
                        page = sc.VerticalScroll.LargeChange; pos = sc.VerticalScroll.Value;
                        hasScroll = true;
                    }
                }
            }

            if (!hasScroll) {
                if (_clipActive) { _clipActive = false; LayoutTarget(); }
                if (Visible) Visible = false;
                return;
            }

            if (!_clipActive) { _clipActive = true; }
            if (!Visible) Visible = true;
            LayoutTarget();
            UpdateRange(min, max, page, pos);
        } catch { }
    }

    private void UpdateRange(int min, int max, int page, int pos) {
        if (min != _min || max != _max || page != _page || pos != _pos) {
            _min = min; _max = max; _page = page; _pos = pos;
            Invalidate();
        }
    }

    private Rectangle GetThumbRect() {
        int padX = Math.Max(3, (Width - 8) / 2);
        int trackH = Math.Max(10, Height - 8);
        int total = Math.Max(1, _max - _min + 1);
        int thumbH = Math.Max(22, (int)Math.Round(trackH * (double)_page / total));
        if (thumbH > trackH) thumbH = trackH;
        int scrollable = Math.Max(1, total - _page);
        int maxTop = Math.Max(0, trackH - thumbH);
        int thumbY = 4 + (int)Math.Round(maxTop * Math.Min(1.0, Math.Max(0.0, (double)(_pos - _min) / scrollable)));
        return new Rectangle(padX, thumbY, Math.Max(5, Width - padX * 2), thumbH);
    }

    protected override void OnPaint(PaintEventArgs e) {
        using (var bg = new SolidBrush(TrackColor)) {
            e.Graphics.FillRectangle(bg, ClientRectangle);
        }
        if (_max <= _min || _page <= 0) return;
        var thumb = GetThumbRect();
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        using (var br = new SolidBrush((_hover || _drag) ? ThumbHoverColor : ThumbColor)) {
            int r = Math.Min(thumb.Width / 2, 4);
            var gp = new GraphicsPath();
            gp.AddArc(thumb.X, thumb.Y, r * 2, r * 2, 180, 90);
            gp.AddArc(thumb.Right - r * 2, thumb.Y, r * 2, r * 2, 270, 90);
            gp.AddArc(thumb.Right - r * 2, thumb.Bottom - r * 2, r * 2, r * 2, 0, 90);
            gp.AddArc(thumb.X, thumb.Bottom - r * 2, r * 2, r * 2, 90, 90);
            gp.CloseFigure();
            e.Graphics.FillPath(br, gp);
            gp.Dispose();
        }
    }

    private void ScrollToY(int mouseY) {
        int trackH = Math.Max(10, Height - 8);
        var thumb = GetThumbRect();
        int maxTop = Math.Max(1, trackH - thumb.Height);
        double ratio = Math.Min(1.0, Math.Max(0.0, (double)(mouseY - 4 - _dragOffsetY) / maxTop));
        int total = Math.Max(1, _max - _min + 1);
        int maxPos = Math.Max(_min, total - _page);
        int targetPos = _min + (int)Math.Round(ratio * (maxPos - _min));

        var dgv = _target as DataGridView;
        if (dgv != null && dgv.RowCount > 0) {
            int rIdx = Math.Min(dgv.RowCount - 1, Math.Max(0, targetPos));
            try { dgv.FirstDisplayedScrollingRowIndex = rIdx; } catch { }
            Sync();
            return;
        }
        var sc = _target as ScrollableControl;
        if (sc != null && !(_target is TextBoxBase)) {
            try { sc.AutoScrollPosition = new Point(-sc.AutoScrollPosition.X, targetPos); } catch { }
            Sync();
            return;
        }
        var rtb = _target as RichTextBox;
        if (rtb != null) {
            var pt = new POINT { X = 0, Y = targetPos };
            SendMessage(rtb.Handle, 0x04DE, IntPtr.Zero, ref pt);
            Sync();
            return;
        }
        SendMessage(_target.Handle, 0x0115, (IntPtr)(4 | ((targetPos & 0xFFFF) << 16)), IntPtr.Zero);
        Sync();
    }

    protected override void OnMouseEnter(EventArgs e) { _hover = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { _hover = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) {
        if (e.Button == MouseButtons.Left) {
            _drag = true;
            var th = GetThumbRect();
            _dragOffsetY = th.Contains(e.Location) ? (e.Y - th.Y) : (th.Height / 2);
            Capture = true;
            ScrollToY(e.Y);
        }
        base.OnMouseDown(e);
    }
    protected override void OnMouseMove(MouseEventArgs e) {
        if (_drag) ScrollToY(e.Y);
        base.OnMouseMove(e);
    }
    protected override void OnMouseUp(MouseEventArgs e) {
        if (_drag) { _drag = false; Capture = false; Invalidate(); }
        base.OnMouseUp(e);
    }
}
'@
    }
} catch { }

function New-DarkScrollHost {
    param($Control, $Theme = $null, [string]$BackRole = 'panel')
    if (-not $Control -or -not ('Op16DarkScrollOverlay' -as [type])) {
        if ($Control) { $Control.Dock = 'Fill' }
        return $Control
    }
    $th = if ($Theme) { $Theme } elseif ($script:Gui -and $script:Gui.Theme) { $script:Gui.Theme } else { $null }
    $hostPanel = New-Object System.Windows.Forms.Panel
    $hostPanel.Dock = 'Fill'
    $clipPanel = New-Object System.Windows.Forms.Panel
    $clipPanel.Dock = 'Fill'
    if ($th) {
        $bg = if ($BackRole -eq 'back') { $th.Back } else { $th.Panel }
        $hostPanel.BackColor = $bg
        $clipPanel.BackColor = $bg
    }
    if ((Get-Command Register-Themed -ErrorAction SilentlyContinue)) {
        Register-Themed -Control $hostPanel -Role $BackRole
        Register-Themed -Control $clipPanel -Role $BackRole
    }
    $Control.Dock = 'None'
    $clipPanel.Controls.Add($Control)
    $ov = New-Object Op16DarkScrollOverlay($Control, $clipPanel)
    $ov.DarkMode = $true
    if ($th) {
        $ov.TrackColor = $th.Panel
        $ov.ThumbColor = $th.Border
        $ov.ThumbHoverColor = if ($th.Name -eq 'dark') { $th.Muted } else { $th.TextDim }
    }
    $hostPanel.Controls.Add($clipPanel)
    $hostPanel.Controls.Add($ov)
    if ($script:Gui -and $null -ne $script:Gui.ScrollOverlays) {
        $script:Gui.ScrollOverlays.Add($ov)
    }
    $hostPanel.Tag = $ov
    return $hostPanel
}

$script:ToolkitFonts = $null

function Initialize-ToolkitFonts {
    if ($script:ToolkitFonts) { return $script:ToolkitFonts }
    $pfc = New-Object System.Drawing.Text.PrivateFontCollection
    $fontsDir = Join-Path $script:Root 'fonts'
    $files = @(
        'MedeoSans-Regular.ttf',
        'MedeoSans-SemiBold.ttf',
        'MedeoSans-Bold.ttf',
        'MedeoMono-Regular.ttf',
        'MedeoMono-Bold.ttf'
    )
    if (Test-Path -LiteralPath $fontsDir) {
        foreach ($fn in $files) {
            $fp = Join-Path $fontsDir $fn
            if (-not (Test-Path -LiteralPath $fp)) { continue }
            try { [void][Op16Dwm]::AddFontResourceEx($fp, 0x10, [IntPtr]::Zero) } catch { }
            try { $pfc.AddFontFile($fp) } catch { }
        }
    }
    $uiFam = $null
    $monoFam = $null
    foreach ($fam in $pfc.Families) {
        if ($fam.Name -like '*Medeo*Sans*') { $uiFam = $fam }
        elseif ($fam.Name -like '*Medeo*Mono*') { $monoFam = $fam }
    }
    $script:ToolkitFonts = [pscustomobject]@{
        Collection = $pfc
        UiFamily   = $uiFam
        MonoFamily = $monoFam
    }
    return $script:ToolkitFonts
}

function New-UiFont {
    param(
        [float]$Size = 9.0,
        [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular,
        [switch]$Mono
    )
    $tf = Initialize-ToolkitFonts
    $fam = if ($Mono) { $tf.MonoFamily } else { $tf.UiFamily }
    if ($fam) {
        try {
            if ($fam.IsStyleAvailable($Style)) {
                return (New-Object System.Drawing.Font($fam, $Size, $Style))
            }
            return (New-Object System.Drawing.Font($fam, $Size, [System.Drawing.FontStyle]::Regular))
        } catch { }
    }
    $fallback = if ($Mono) { 'Consolas' } else { 'Segoe UI' }
    return (New-Object System.Drawing.Font($fallback, $Size, $Style))
}

function Enable-AppDarkMode {
    param([bool]$Dark)
    try {
        [void][Op16Dwm]::SetPreferredAppMode($(if ($Dark) { 2 } else { 0 }))
        [Op16Dwm]::FlushMenuThemes()
    } catch { }
}

function Set-DarkTitleBar {
    param($Form, [bool]$Dark)
    if (-not $Form) { return }
    Enable-AppDarkMode -Dark $Dark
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
    $applyToHandle = {
        param($ctrl, [bool]$isD, [string]$tName)
        try {
            if ($ctrl.IsHandleCreated) {
                try { [void][Op16Dwm]::AllowDarkModeForWindow($ctrl.Handle, $isD) } catch { }
                [void][Op16Dwm]::SetWindowTheme($ctrl.Handle, $tName, $null)
                try { [void][Op16Dwm]::SendMessage($ctrl.Handle, 0x031A, [IntPtr]::Zero, [IntPtr]::Zero) } catch { }
            }
        } catch { }
    }
    & $applyToHandle $Control $Dark $themeName
    try {
        foreach ($ch in $Control.Controls) {
            $tn = $ch.GetType().Name
            if ($tn -in @('VScrollBar', 'HScrollBar', 'ScrollBar')) {
                & $applyToHandle $ch $Dark $(if ($Dark) { 'DarkMode_Explorer' } else { 'Explorer' })
                if (-not $ch.Tag) {
                    $ch.Tag = 'sbHooked'
                    $ch.Add_HandleCreated({
                        param($s, $e)
                        $isDarkNow = ($script:Gui -and $script:Gui.Theme -and $script:Gui.Theme.Name -eq 'dark')
                        try { [void][Op16Dwm]::AllowDarkModeForWindow($s.Handle, $isDarkNow) } catch { }
                        try { [void][Op16Dwm]::SetWindowTheme($s.Handle, $(if ($isDarkNow) { 'DarkMode_Explorer' } else { 'Explorer' }), $null) } catch { }
                    })
                }
            }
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
