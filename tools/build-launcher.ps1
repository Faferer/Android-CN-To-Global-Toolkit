# build-launcher.ps1 - генерирует assets\app.ico и компилирует AndroidToolkit.exe из tools\ToolkitLauncher.cs.
param([switch]$IconOnly)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$AssetsDir = Join-Path $Root 'assets'
if (-not (Test-Path -LiteralPath $AssetsDir)) { New-Item -ItemType Directory -Path $AssetsDir -Force | Out-Null }

Add-Type -AssemblyName System.Drawing

function New-RoundRectPath {
    param([float]$X, [float]$Y, [float]$W, [float]$H, [float]$R)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $R * 2
    $path.AddArc($X, $Y, $d, $d, 180, 90)
    $path.AddArc($X + $W - $d, $Y, $d, $d, 270, 90)
    $path.AddArc($X + $W - $d, $Y + $H - $d, $d, $d, 0, 90)
    $path.AddArc($X, $Y + $H - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Render-IconBitmap {
    param([int]$Size)
    $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([System.Drawing.Color]::Transparent)

    $pad = [float]($Size * 0.06)
    $w = [float]($Size - $pad * 2)
    $h = $w
    $r = [float]($Size * 0.22)
    $bgPath = New-RoundRectPath -X $pad -Y $pad -W $w -H $h -R $r

    $pt1 = New-Object System.Drawing.PointF($pad, $pad)
    $pt2 = New-Object System.Drawing.PointF(([float]($pad + $w)), ([float]($pad + $h)))
    $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush($pt1, $pt2,
        [System.Drawing.Color]::FromArgb(255, 22, 54, 47),
        [System.Drawing.Color]::FromArgb(255, 38, 138, 108)
    )
    $g.FillPath($grad, $bgPath)

    $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 145, 226, 198), [Math]::Max(1.0, $Size * 0.03))
    $g.DrawPath($borderPen, $bgPath)

    # Стилизованный корпус смартфона по центру
    $pw = [float]($Size * 0.42)
    $ph = [float]($Size * 0.66)
    $px = [float](($Size - $pw) / 2.0)
    $py = [float](($Size - $ph) / 2.0)
    $pr = [float]($Size * 0.07)
    $phonePath = New-RoundRectPath -X $px -Y $py -W $pw -H $ph -R $pr

    $phoneBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(235, 16, 30, 27))
    $g.FillPath($phoneBrush, $phonePath)
    $phonePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 236, 248, 244), [Math]::Max(1.2, $Size * 0.04))
    $g.DrawPath($phonePen, $phonePath)

    # Экран внутри телефона
    $sp = [float]($Size * 0.055)
    $scrX = [float]($px + $sp)
    $scrY = [float]($py + $sp * 1.4)
    $scrW = [float]($pw - $sp * 2)
    $scrH = [float]($ph - $sp * 2.8)
    $scrR = [float]([Math]::Max(1.0, $pr * 0.5))
    $scrPath = New-RoundRectPath -X $scrX -Y $scrY -W $scrW -H $scrH -R $scrR
    $scrBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 48, 178, 138))
    $g.FillPath($scrBrush, $scrPath)

    # Белая галочка оптимизации / глобализации на экране
    $cPen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, [Math]::Max(1.4, $Size * 0.055))
    $cPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $cPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $cPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pA = New-Object System.Drawing.PointF(([float]($px + $pw * 0.30)), ([float]($py + $ph * 0.52)))
    $pB = New-Object System.Drawing.PointF(([float]($px + $pw * 0.46)), ([float]($py + $ph * 0.65)))
    $pC = New-Object System.Drawing.PointF(([float]($px + $pw * 0.72)), ([float]($py + $ph * 0.39)))
    $pts = [System.Drawing.PointF[]]@($pA, $pB, $pC)
    $g.DrawLines($cPen, $pts)

    $cPen.Dispose(); $scrBrush.Dispose(); $scrPath.Dispose()
    $phonePen.Dispose(); $phoneBrush.Dispose(); $phonePath.Dispose()
    $borderPen.Dispose(); $grad.Dispose(); $bgPath.Dispose()
    $g.Dispose()
    return $bmp
}

function Convert-BitmapToIcoEntry {
    param([System.Drawing.Bitmap]$Bmp, [switch]$UsePng)
    if ($UsePng) {
        $ms = New-Object System.IO.MemoryStream
        $Bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bytes = $ms.ToArray()
        $ms.Dispose()
        return ,$bytes
    }
    $w = $Bmp.Width
    $h = $Bmp.Height
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    # BITMAPINFOHEADER (40 bytes)
    $bw.Write([uint32]40)
    $bw.Write([int32]$w)
    $bw.Write([int32]($h * 2))
    $bw.Write([uint16]1)
    $bw.Write([uint16]32)
    $bw.Write([uint32]0)
    $bw.Write([uint32]($w * $h * 4))
    $bw.Write([int32]0); $bw.Write([int32]0); $bw.Write([uint32]0); $bw.Write([uint32]0)
    # XOR mask: bottom-up BGRA
    for ($y = $h - 1; $y -ge 0; $y--) {
        for ($x = 0; $x -lt $w; $x++) {
            $c = $Bmp.GetPixel($x, $y)
            $bw.Write([byte]$c.B); $bw.Write([byte]$c.G); $bw.Write([byte]$c.R); $bw.Write([byte]$c.A)
        }
    }
    # AND mask: 1-bpp rows padded to 4-byte boundary (bottom-up)
    $stride = [int]((($w + 31) -shr 5) * 4)
    $zeros = New-Object byte[] ($stride * $h)
    $bw.Write($zeros)
    $bw.Flush()
    $bytes = $ms.ToArray()
    $bw.Close(); $ms.Dispose()
    return ,$bytes
}

$sizes = @(16, 32, 48, 64, 256)
$entries = @()
foreach ($sz in $sizes) {
    $bmp = Render-IconBitmap -Size $sz
    $entries += ,(Convert-BitmapToIcoEntry -Bmp $bmp -UsePng:($sz -ge 256))
    $bmp.Dispose()
}

$icoPath = Join-Path $AssetsDir 'app.ico'
$fs = New-Object System.IO.FileStream($icoPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0)
$bw.Write([uint16]1)
$bw.Write([uint16]$sizes.Count)

$offset = 6 + (16 * $sizes.Count)
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $sz = $sizes[$i]
    $data = $entries[$i]
    $bDim = if ($sz -ge 256) { [byte]0 } else { [byte]$sz }
    $bw.Write($bDim)
    $bw.Write($bDim)
    $bw.Write([byte]0)
    $bw.Write([byte]0)
    $bw.Write([uint16]1)
    $bw.Write([uint16]32)
    $bw.Write([uint32]$data.Length)
    $bw.Write([uint32]$offset)
    $offset += $data.Length
}
foreach ($data in $entries) { $bw.Write($data) }
$bw.Flush(); $bw.Close(); $fs.Close()
Write-Host ('Generated icon: ' + $icoPath + ' (' + (Get-Item $icoPath).Length + ' bytes)')

if ($IconOnly) { return }

$csc = @(
    "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
    "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

if (-not $csc) { throw 'csc.exe (.NET Framework 4.x) не найден.' }

$srcCs = Join-Path $PSScriptRoot 'ToolkitLauncher.cs'
$outExe = Join-Path $Root 'AndroidToolkit.exe'
$argsCsc = @(
    '/nologo',
    '/target:winexe',
    '/optimize+',
    ('/win32icon:' + $icoPath),
    ('/out:' + $outExe),
    '/r:System.Windows.Forms.dll',
    $srcCs
)
& $csc @argsCsc
if ($LASTEXITCODE -ne 0) { throw ('csc завершился с кодом ' + $LASTEXITCODE) }
Write-Host ('Compiled launcher: ' + $outExe + ' (' + (Get-Item $outExe).Length + ' bytes)')
