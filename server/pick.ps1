# Lets the user drag a box on a picture of the CapCut window. Prints "x y w h" as fractions of the window, "cancel" or "timeout".
param([string]$Image, [int]$Left, [int]$Top, [int]$Width, [int]$Height, [int]$Minutes = 10, [string]$Detail64 = '', [int]$Seconds = 60)
$ErrorActionPreference = 'Stop'
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class K {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }
}
'@
[K]::Dpi()
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$detail = if ($Detail64) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Detail64)) } else { '' }
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako CapCut" WindowStyle="None" ResizeMode="NoResize" Background="Black" Topmost="True" ShowInTaskbar="False" WindowStartupLocation="Manual" Left="-9000" Top="-9000" Width="400" Height="300" Cursor="Cross" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI">
 <Window.Resources><LinearGradientBrush x:Key="Siri" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#FF9640" Offset="0"/><GradientStop Color="#FF3A5C" Offset=".22"/><GradientStop Color="#F642BE" Offset=".4"/><GradientStop Color="#8C54FF" Offset=".6"/><GradientStop Color="#3A78FF" Offset=".8"/><GradientStop Color="#40D6FF" Offset="1"/></LinearGradientBrush></Window.Resources>
 <Grid x:Name="Root"><Image x:Name="Pic" Stretch="Fill"/>
  <Path x:Name="Dim" Fill="#8C0A0B12"/>
  <Canvas><Rectangle x:Name="Glow" RadiusX="12" RadiusY="12" Stroke="{StaticResource Siri}" StrokeThickness="10" Opacity=".7" Visibility="Hidden"><Rectangle.Effect><BlurEffect Radius="22"/></Rectangle.Effect></Rectangle><Rectangle x:Name="Box" RadiusX="10" RadiusY="10" Stroke="{StaticResource Siri}" StrokeThickness="3" Visibility="Hidden"/></Canvas>
  <Border x:Name="Tip" VerticalAlignment="Top" HorizontalAlignment="Center" Margin="0,56,0,0" CornerRadius="24" Background="#E6141620" BorderBrush="{StaticResource Siri}" BorderThickness="2" Padding="26,14" IsHitTestVisible="False"><StackPanel>
   <TextBlock Text="Drag a box around the part Claude may work in" Foreground="White" FontSize="18" FontWeight="SemiBold" TextAlignment="Center"/><TextBlock x:Name="What" Foreground="White" FontSize="14" TextAlignment="Center" Margin="0,4,0,0"/><TextBlock x:Name="Note" Foreground="#CCFFFFFF" FontSize="13" TextAlignment="Center" Margin="0,4,0,0"/></StackPanel></Border>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pic', 'Dim', 'Glow', 'Box', 'Tip', 'What', 'Note') { $e[$n] = $w.FindName($n) }
$bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.UriSource = New-Object Uri $Image; $bi.EndInit(); $e.Pic.Source = $bi
$e.What.Text = $detail
$script:answer = 'cancel'; $script:from = $null
function Draw($a, $b) {
  $full = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $e.Root.ActualWidth, $e.Root.ActualHeight)
  if (-not $a) { $e.Dim.Data = $full; return }
  $q = New-Object Windows.Rect $a, $b
  $e.Dim.Data = New-Object Windows.Media.CombinedGeometry ([Windows.Media.GeometryCombineMode]::Exclude), $full, (New-Object Windows.Media.RectangleGeometry $q, 10, 10)
  foreach ($s in $e.Box, $e.Glow) { $s.Visibility = 'Visible'; $s.Width = $q.Width; $s.Height = $q.Height; [Windows.Controls.Canvas]::SetLeft($s, $q.X); [Windows.Controls.Canvas]::SetTop($s, $q.Y) }
}
$w.Add_SourceInitialized({ [void][K]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), $Left, $Top, $Width, $Height, 0x10) })
$w.Add_ContentRendered({ Draw $null $null; [void]$w.Activate() })
$w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.Close() } })
$w.Add_MouseLeftButtonDown({ $script:from = $_.GetPosition($e.Root); $e.Tip.Visibility = 'Hidden'; [void]$w.CaptureMouse() })
$w.Add_MouseMove({ if ($script:from) { Draw $script:from ($_.GetPosition($e.Root)) } })
$w.Add_MouseLeftButtonUp({
  if (-not $script:from) { return }
  $W0 = $e.Root.ActualWidth; $H0 = $e.Root.ActualHeight; $p = $_.GetPosition($e.Root); $w.ReleaseMouseCapture()
  $x1 = [Math]::Max(0, [Math]::Min($p.X, $script:from.X)); $y1 = [Math]::Max(0, [Math]::Min($p.Y, $script:from.Y)); $x2 = [Math]::Min($W0, [Math]::Max($p.X, $script:from.X)); $y2 = [Math]::Min($H0, [Math]::Max($p.Y, $script:from.Y)); $script:from = $null
  if ($x2 - $x1 -lt 24 -or $y2 - $y1 -lt 24) { foreach ($s in $e.Box, $e.Glow) { $s.Visibility = 'Hidden' }; $e.Tip.Visibility = 'Visible'; Draw $null $null; return }   # too small: a slip, try again
  $script:answer = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.#####} {1:0.#####} {2:0.#####} {3:0.#####}', $x1 / $W0, $y1 / $H0, ($x2 - $x1) / $W0, ($y2 - $y1) / $H0)
  $w.Close()
})
$end = (Get-Date).AddSeconds($Seconds); $tick = New-Object Windows.Threading.DispatcherTimer; $tick.Interval = [TimeSpan]::FromMilliseconds(250)
$show = { $s = [Math]::Ceiling(($end - (Get-Date)).TotalSeconds); if ($s -le 0 -and -not $script:from) { $script:answer = 'timeout'; $w.Close() } else { $e.Note.Text = "Claude can click inside it for $Minutes minutes. Esc cancels. $([Math]::Max(0, $s)) s left." } }
$tick.Add_Tick($show); & $show; $tick.Start()
[void]$w.ShowDialog(); $tick.Stop()
Write-Output $script:answer
