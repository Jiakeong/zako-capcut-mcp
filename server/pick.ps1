# Lets the user drag a box on a picture of the CapCut window. Prints "x y w h" as fractions of the window, "cancel" or "timeout".
# With -Ask64 a card then asks what should change there, and the typed words follow as a fifth part (UTF-8 in base64). -Whole: only the card, no box.
param([string]$Image, [int]$Left, [int]$Top, [int]$Width, [int]$Height, [int]$Minutes = 10, [string]$Detail64 = '', [int]$Seconds = 60, [string]$Title64 = '', [string]$Save = '', [string]$Ask64 = '', [string]$Ok64 = '', [string]$No64 = '', [switch]$Whole, [string]$Lang = 'en')
$ErrorActionPreference = 'Stop'
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class K {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
  public static void Front(IntPtr h) { uint a = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), b = GetCurrentThreadId(); if (a != b) AttachThreadInput(b, a, true); SetForegroundWindow(h); if (a != b) AttachThreadInput(b, a, false); }
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }
}
'@
[K]::Dpi()
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
function Words64($s) { if ($s) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($s)) } else { '' } }
$detail = Words64 $Detail64
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako CapCut" WindowStyle="None" ResizeMode="NoResize" Background="Black" Topmost="True" ShowInTaskbar="False" WindowStartupLocation="Manual" Left="-9000" Top="-9000" Width="400" Height="300" Cursor="Cross" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI">
 <Window.Resources><LinearGradientBrush x:Key="Siri" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#FFFFFF" Offset="0"/><GradientStop Color="#F6A630" Offset=".3"/><GradientStop Color="#FFF6D8" Offset=".55"/><GradientStop Color="#FBD65A" Offset=".8"/><GradientStop Color="#FFFFFF" Offset="1"/></LinearGradientBrush>
  <Style TargetType="Button"><Setter Property="Height" Value="38"/><Setter Property="Padding" Value="20,0"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Background" Value="#EFEFEF"/><Setter Property="Foreground" Value="#2A2A2A"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="19" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" BorderBrush="#F6A630" BorderThickness="0"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value=".85"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="2"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></Window.Resources>
 <Grid x:Name="Root"><Image x:Name="Pic" Stretch="Fill"/>
  <Path x:Name="Dim" Fill="#8C0A0B12"/>
  <Canvas><Rectangle x:Name="Glow" RadiusX="12" RadiusY="12" Stroke="{StaticResource Siri}" StrokeThickness="10" Opacity=".7" Visibility="Hidden"><Rectangle.Effect><BlurEffect Radius="22"/></Rectangle.Effect></Rectangle><Rectangle x:Name="Box" RadiusX="10" RadiusY="10" Stroke="{StaticResource Siri}" StrokeThickness="3" Visibility="Hidden"/></Canvas>
  <Border x:Name="Tip" VerticalAlignment="Top" HorizontalAlignment="Center" Margin="0,56,0,0" CornerRadius="24" Background="#F5FFFFFF" BorderBrush="{StaticResource Siri}" BorderThickness="2" Padding="26,14" IsHitTestVisible="False"><StackPanel>
   <TextBlock x:Name="Head" Text="Drag a box around the part Claude may work in" Foreground="#2A2A2A" FontSize="18" FontWeight="SemiBold" TextAlignment="Center"/><TextBlock x:Name="What" Foreground="#2A2A2A" FontSize="14" TextAlignment="Center" Margin="0,4,0,0"/><TextBlock x:Name="Note" Foreground="#CC2A2A2A" FontSize="13" TextAlignment="Center" Margin="0,4,0,0"/></StackPanel></Border>
  <Border x:Name="Entry" Visibility="Collapsed" Width="460" HorizontalAlignment="Left" VerticalAlignment="Top" CornerRadius="26" Background="#FCFFFFFF" BorderBrush="{StaticResource Siri}" BorderThickness="2" Padding="22,18,22,18" Cursor="Arrow"><StackPanel>
   <TextBlock x:Name="Ask" Foreground="#2A2A2A" FontSize="17" FontWeight="SemiBold"/>
   <Border CornerRadius="14" Background="#F4F4F4" Margin="0,12,0,14" Padding="10,8"><TextBox x:Name="Said" Background="Transparent" BorderThickness="0" Foreground="#2A2A2A" FontSize="16" TextWrapping="Wrap" MinHeight="48" MaxHeight="150" MaxLength="600" AcceptsReturn="False" VerticalScrollBarVisibility="Auto" Cursor="IBeam"/></Border>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right"><Button x:Name="No"/><Button x:Name="Ok" Background="#2A2A2A" Foreground="White" Margin="10,0,0,0" IsDefault="True"/></StackPanel></StackPanel></Border>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pic', 'Dim', 'Glow', 'Box', 'Tip', 'What', 'Note', 'Head', 'Entry', 'Ask', 'Said', 'No', 'Ok') { $e[$n] = $w.FindName($n) }
$bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.UriSource = New-Object Uri $Image; $bi.EndInit(); $e.Pic.Source = $bi
$e.What.Text = $detail; $left = 'Claude can click inside it for {0} minutes. Esc cancels. {1} s left.'
if ($Lang -eq 'zh') { $e.Head.Text = [Regex]::Unescape('\u6846\u4f4f Claude \u53ef\u4ee5\u52a8\u7684\u5730\u65b9'); $left = [Regex]::Unescape('{0} \u5206\u949f\u5185 Claude \u53ef\u4ee5\u70b9\u51fb\u6846\u91cc\u9762\u3002\u6309 Esc \u53d6\u6d88\u3002\u8fd8\u6709 {1} \u79d2\u3002') }
# Marking a place to change (capcut_review): other words, at the bottom, because the glowing sign is at the top.
if ($Title64) { $e.Head.Text = Words64 $Title64; $e.Tip.VerticalAlignment = 'Bottom'; $e.Tip.Margin = '0,0,0,56'; $e.Note.Visibility = 'Collapsed' }
$script:answer = 'cancel'; $script:from = $null; $script:writing = $false; $script:place = '0 0 0 0'
# The card for typing, next to the box: below it, above it, or inside it, wherever there is room.
function Start-Writing($q) {
  $script:writing = $true; $script:end = (Get-Date).AddMinutes(10); $w.Cursor = [Windows.Input.Cursors]::Arrow; $e.Tip.Visibility = 'Hidden'; $e.Ask.Text = Words64 $Ask64; $e.Ok.Content = Words64 $Ok64; $e.No.Content = Words64 $No64; $e.Entry.Visibility = 'Visible'
  $e.Entry.Measure((New-Object Windows.Size 460, 1000)); $h = $e.Entry.DesiredSize.Height; $W0 = $e.Root.ActualWidth; $H0 = $e.Root.ActualHeight
  $cx = if ($q) { $q.X + $q.Width / 2 } else { $W0 / 2 }; $y = if (-not $q) { ($H0 - $h) / 2 } elseif ($q.Bottom + 16 + $h -lt $H0 - 20) { $q.Bottom + 16 } elseif ($q.Y - 16 - $h -gt 130) { $q.Y - 16 - $h } else { $H0 - $h - 36 }
  $e.Entry.Margin = New-Object Windows.Thickness ([Math]::Max(16, [Math]::Min($W0 - 476, $cx - 230))), ([Math]::Max(16, $y)), 0, 0
  [K]::Front((New-Object Windows.Interop.WindowInteropHelper $w).Handle); [void]$w.Activate(); [void]$e.Said.Focus()
}
$e.No.Add_Click({ $script:answer = 'cancel'; $w.Close() })
$e.Ok.Add_Click({ $s = $e.Said.Text.Trim(); if ($s) { $script:answer = $script:place + ' ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)); $w.Close() } else { [void]$e.Said.Focus() } })
function Draw($a, $b) {
  $full = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $e.Root.ActualWidth, $e.Root.ActualHeight)
  if (-not $a) { $e.Dim.Data = $full; return }
  $q = New-Object Windows.Rect $a, $b
  $e.Dim.Data = New-Object Windows.Media.CombinedGeometry ([Windows.Media.GeometryCombineMode]::Exclude), $full, (New-Object Windows.Media.RectangleGeometry $q, 10, 10)
  foreach ($s in $e.Box, $e.Glow) { $s.Visibility = 'Visible'; $s.Width = $q.Width; $s.Height = $q.Height; [Windows.Controls.Canvas]::SetLeft($s, $q.X); [Windows.Controls.Canvas]::SetTop($s, $q.Y) }
}
$w.Add_SourceInitialized({ [void][K]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), $Left, $Top, $Width, $Height, 0x10) })
$w.Add_ContentRendered({ Draw $null $null; [void]$w.Activate(); if ($Whole) { Start-Writing $null } })
$w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.Close() } })
$w.Add_MouseLeftButtonDown({ if ($script:writing) { return }; $script:from = $_.GetPosition($e.Root); $e.Tip.Visibility = 'Hidden'; [void]$w.CaptureMouse() })
$w.Add_MouseMove({ if ($script:from) { Draw $script:from ($_.GetPosition($e.Root)) } })
$w.Add_MouseLeftButtonUp({
  if (-not $script:from) { return }
  $W0 = $e.Root.ActualWidth; $H0 = $e.Root.ActualHeight; $p = $_.GetPosition($e.Root); $w.ReleaseMouseCapture()
  $x1 = [Math]::Max(0, [Math]::Min($p.X, $script:from.X)); $y1 = [Math]::Max(0, [Math]::Min($p.Y, $script:from.Y)); $x2 = [Math]::Min($W0, [Math]::Max($p.X, $script:from.X)); $y2 = [Math]::Min($H0, [Math]::Max($p.Y, $script:from.Y)); $script:from = $null
  if ($x2 - $x1 -lt 24 -or $y2 - $y1 -lt 24) { foreach ($s in $e.Box, $e.Glow) { $s.Visibility = 'Hidden' }; $e.Tip.Visibility = 'Visible'; Draw $null $null; return }   # too small: a slip, try again
  $script:answer = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.#####} {1:0.#####} {2:0.#####} {3:0.#####}', $x1 / $W0, $y1 / $H0, ($x2 - $x1) / $W0, ($y2 - $y1) / $H0)
  if ($Save) {   # the whole picture, with everything outside the box darker
    $k = [Math]::Min(1, 1200 / $W0); $v = New-Object Windows.Media.DrawingVisual; $dc = $v.RenderOpen(); $dc.PushTransform((New-Object Windows.Media.ScaleTransform $k, $k)); $dc.DrawRectangle((New-Object Windows.Media.VisualBrush $e.Root), $null, (New-Object Windows.Rect 0, 0, $W0, $H0)); $dc.Close()
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($W0 * $k)), ([int]($H0 * $k)), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32); $bmp.Render($v); $png = New-Object Windows.Media.Imaging.PngBitmapEncoder; $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp)); $f = [IO.File]::Create($Save); $png.Save($f); $f.Dispose()
  }
  if ($Ask64) { $script:place = $script:answer; $script:answer = 'cancel'; Start-Writing (New-Object Windows.Rect $x1, $y1, ($x2 - $x1), ($y2 - $y1)) } else { $w.Close() }
})
$script:end = (Get-Date).AddSeconds($Seconds); $tick = New-Object Windows.Threading.DispatcherTimer; $tick.Interval = [TimeSpan]::FromMilliseconds(250)
$show = { $s = [Math]::Ceiling(($script:end - (Get-Date)).TotalSeconds); if ($s -le 0 -and -not $script:from) { $script:answer = 'timeout'; $w.Close() } else { $e.Note.Text = $left -f $Minutes, [Math]::Max(0, $s) } }
$tick.Add_Tick($show); & $show; $tick.Start()
[void]$w.ShowDialog(); $tick.Stop()
Write-Output $script:answer
