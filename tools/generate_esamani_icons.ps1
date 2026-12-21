Add-Type -AssemblyName System.Drawing

$sourcePath = 'D:\Pictures\iconesamani.jpg'
$source = [System.Drawing.Image]::FromFile($sourcePath)

function New-Icon([string]$path, [int]$size) {
    $bitmap = New-Object System.Drawing.Bitmap $size, $size
    $bitmap.SetResolution(96, 96)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.Clear([System.Drawing.Color]::White)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    $scale = [Math]::Min(($size * 0.92) / $source.Width, ($size * 0.92) / $source.Height)
    $width = [int]($source.Width * $scale)
    $height = [int]($source.Height * $scale)
    $x = [int](($size - $width) / 2)
    $y = [int](($size - $height) / 2)
    $graphics.DrawImage($source, $x, $y, $width, $height)
    $graphics.Dispose()
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
}

$android = @{
    'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96;
    'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192
}
foreach ($entry in $android.GetEnumerator()) {
    New-Icon "android\app\src\main\res\$($entry.Key)\ic_launcher.png" $entry.Value
}

$ios = @{
    'Icon-App-20x20@1x.png' = 20; 'Icon-App-20x20@2x.png' = 40; 'Icon-App-20x20@3x.png' = 60;
    'Icon-App-29x29@1x.png' = 29; 'Icon-App-29x29@2x.png' = 58; 'Icon-App-29x29@3x.png' = 87;
    'Icon-App-40x40@1x.png' = 40; 'Icon-App-40x40@2x.png' = 80; 'Icon-App-40x40@3x.png' = 120;
    'Icon-App-60x60@2x.png' = 120; 'Icon-App-60x60@3x.png' = 180;
    'Icon-App-76x76@1x.png' = 76; 'Icon-App-76x76@2x.png' = 152; 'Icon-App-83.5x83.5@2x.png' = 167;
    'Icon-App-1024x1024@1x.png' = 1024
}
foreach ($entry in $ios.GetEnumerator()) {
    New-Icon "ios\Runner\Assets.xcassets\AppIcon.appiconset\$($entry.Key)" $entry.Value
}

$source.Dispose()
