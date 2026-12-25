# Lets the user drag a box on a picture of the CapCut window. Prints "x y w h" as fractions of the window, "cancel" or "timeout".
# With -Ask64 a card then asks what should change there, and the typed words follow as a fifth part (UTF-8 in base64), or "~" when they would rather say it (-Talk64). -Whole: only the card, no box.
param([string]$Image, [int]$Left, [int]$Top, [int]$Width, [int]$Height, [int]$Minutes = 10, [string]$Detail64 = '', [int]$Seconds = 60, [string]$Title64 = '', [string]$Save = '', [string]$Ask64 = '', [string]$Ok64 = '', [string]$No64 = '', [string]$Talk64 = '', [switch]$Whole, [int]$Number = 0, [string]$Lang = 'en', [string]$Skin = 'amber')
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
. "$PSScriptRoot\skin.ps1"
function Words64($s) { if ($s) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($s)) } else { '' } }
$detail = Words64 $Detail64
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako CapCut" WindowStyle="None" ResizeMode="NoResize" Background="Black" Topmost="True" ShowInTaskbar="False" WindowStartupLocation="Manual" Left="-9000" Top="-9000" Width="400" Height="300" Cursor="Cross" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI">
 <Window.Resources><Style TargetType="Button"><Setter Property="Height" Value="38"/><Setter Property="Padding" Value="20,0"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Background" Value="{DynamicResource soft}"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="19" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" BorderBrush="{DynamicResource ink}" BorderThickness="0"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value=".85"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="2"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></Window.Resources>
 <Grid x:Name="Root"><Image x:Name="Pic" Stretch="Fill"/>
  <Path x:Name="Dim" Fill="#8C0A0B12"/>
  <Canvas><Rectangle x:Name="Glow" RadiusX="12" RadiusY="12" Stroke="{DynamicResource lit}" StrokeThickness="10" Opacity=".7" Visibility="Hidden"><Rectangle.Effect><BlurEffect Radius="22"/></Rectangle.Effect></Rectangle><Rectangle x:Name="Box" RadiusX="10" RadiusY="10" Stroke="{DynamicResource lit}" StrokeThickness="3" Visibility="Hidden"/></Canvas>
  <Border x:Name="Tip" VerticalAlignment="Top" HorizontalAlignment="Center" Margin="0,56,0,0" CornerRadius="24" Background="{DynamicResource tip}" BorderBrush="{DynamicResource lit}" BorderThickness="2" Padding="26,14" IsHitTestVisible="False"><StackPanel>
   <TextBlock x:Name="Head" Text="Drag a box around the part Claude may work in" Foreground="{DynamicResource ink}" FontSize="18" FontWeight="SemiBold" TextAlignment="Center"/><TextBlock x:Name="What" Foreground="{DynamicResource ink}" FontSize="14" TextAlignment="Center" Margin="0,4,0,0"/><TextBlock x:Name="Note" Foreground="{DynamicResource quiet}" FontSize="13" TextAlignment="Center" Margin="0,4,0,0"/></StackPanel></Border>
  <Rectangle x:Name="Pane" Visibility="Collapsed" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False"/>
  <Border x:Name="Entry" Visibility="Collapsed" Width="460" HorizontalAlignment="Left" VerticalAlignment="Top" CornerRadius="26" Background="{DynamicResource card}" BorderBrush="{DynamicResource lit}" BorderThickness="2" Padding="22,18,22,18" Cursor="Arrow"><StackPanel>
   <TextBlock x:Name="Ask" Foreground="{DynamicResource ink}" FontSize="17" FontWeight="SemiBold"/>
   <Border CornerRadius="14" Background="{DynamicResource soft}" Margin="0,12,0,14" Padding="10,8"><TextBox x:Name="Said" CaretBrush="{DynamicResource ink}" Background="Transparent" BorderThickness="0" Foreground="{DynamicResource ink}" FontSize="16" TextWrapping="Wrap" MinHeight="48" MaxHeight="150" MaxLength="600" AcceptsReturn="False" VerticalScrollBarVisibility="Auto" Cursor="IBeam"/></Border>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right"><Button x:Name="Talk" Margin="0,0,10,0" Visibility="Collapsed"/><Button x:Name="No"/><Button x:Name="Ok" Background="{DynamicResource main}" Foreground="{DynamicResource onmain}" Margin="10,0,0,0" IsDefault="True"/></StackPanel></StackPanel></Border>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pic', 'Dim', 'Glow', 'Box', 'Tip', 'What', 'Note', 'Head', 'Entry', 'Pane', 'Ask', 'Said', 'No', 'Ok', 'Talk') { $e[$n] = $w.FindName($n) }
Use-Skin $w $Skin
$bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.UriSource = New-Object Uri $Image; $bi.EndInit(); $e.Pic.Source = $bi
$e.What.Text = $detail; $count = 'Claude can click inside it for {0} minutes. Esc cancels. {1} s left.'
if ($Lang -eq 'zh') { $e.Head.Text = [Regex]::Unescape('\u6846\u4f4f Claude \u53ef\u4ee5\u52a8\u7684\u5730\u65b9'); $count = [Regex]::Unescape('{0} \u5206\u949f\u5185 Claude \u53ef\u4ee5\u70b9\u51fb\u6846\u91cc\u9762\u3002\u6309 Esc \u53d6\u6d88\u3002\u8fd8\u6709 {1} \u79d2\u3002') }
if ($Title64) { $e.Head.Text = Words64 $Title64; $e.Tip.VerticalAlignment = 'Bottom'; $e.Tip.Margin = '0,0,0,56'; $e.Note.Visibility = 'Collapsed' }
$script:answer = 'cancel'; $script:from = $null; $script:writing = $false; $script:place = '0 0 0 0'
$script:glass = $null
function Lay-Glass {
  if (-not $script:glass) { return }
  $m = $e.Entry.Margin; $a = 460 + 88; $b = $e.Entry.ActualHeight + 88; $e.Pane.Margin = New-Object Windows.Thickness ($m.Left - 44), ($m.Top - 44), -44, -44; $e.Pane.Width = $a; $e.Pane.Height = $b
  $v = New-Object Windows.Media.ImageBrush $bi; $v.Stretch = 'Fill'; $v.Viewbox = New-Object Windows.Rect (($m.Left - 44) / $e.Root.ActualWidth), (($m.Top - 44) / $e.Root.ActualHeight), ($a / $e.Root.ActualWidth), ($b / $e.Root.ActualHeight); $e.Pane.Fill = $v
  $script:glass.ToH = $e.Entry.ActualHeight / 2; $script:glass.Y = $b / 2
}
function Make-Glass {
  try {
    if (-not [Windows.Media.RenderCapability]::IsPixelShaderVersionSupported(3, 0)) { return }
    Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\glass.cs")) -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml
    $script:glass = New-Object Glass $w, $e.Pane; $script:glass.ToW = 230; $script:glass.Round = 26; $script:glass.Light = 0.7; $script:glass.Haze = 0.7; Set-Glass $script:glass $Skin 0.46
    $e.Entry.UpdateLayout(); Lay-Glass; $e.Pane.Visibility = 'Visible'; $e.Entry.Background = $null; $e.Entry.BorderBrush = [Windows.Media.Brushes]::Transparent; $script:glass.StartOn($e.Pane.Fill); $e.Entry.Add_SizeChanged({ Lay-Glass })
  } catch { $script:glass = $null; $e.Pane.Visibility = 'Collapsed'; $e.Entry.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'card') }
}
function Start-Writing($q) {
  $script:writing = $true; $script:end = (Get-Date).AddMinutes(10); $w.Cursor = [Windows.Input.Cursors]::Arrow; $e.Tip.Visibility = 'Hidden'; $e.Ask.Text = Words64 $Ask64; $e.Ok.Content = Words64 $Ok64; $e.No.Content = Words64 $No64; if ($Talk64) { $e.Talk.Content = Words64 $Talk64; $e.Talk.Visibility = 'Visible' }; $e.Entry.Visibility = 'Visible'
  $e.Entry.Measure((New-Object Windows.Size 460, 1000)); $h = $e.Entry.DesiredSize.Height; $W0 = $e.Root.ActualWidth; $H0 = $e.Root.ActualHeight
  $cx = if ($q) { $q.X + $q.Width / 2 } else { $W0 / 2 }; $y = if (-not $q) { ($H0 - $h) / 2 } elseif ($q.Bottom + 16 + $h -lt $H0 - 20) { $q.Bottom + 16 } elseif ($q.Y - 16 - $h -gt 130) { $q.Y - 16 - $h } else { $H0 - $h - 36 }
  $e.Entry.Margin = New-Object Windows.Thickness ([Math]::Max(16, [Math]::Min($W0 - 476, $cx - 230))), ([Math]::Max(16, $y)), 0, 0; Make-Glass
  [K]::Front((New-Object Windows.Interop.WindowInteropHelper $w).Handle); [void]$w.Activate(); [void]$e.Said.Focus()
}
$e.Talk.Add_Click({ $script:answer = $script:place + ' ~'; $w.Close() })
$e.No.Add_Click({ $script:answer = 'cancel'; $w.Close() })
$e.Ok.Add_Click({ $s = $e.Said.Text.Trim(); if ($s) { $script:answer = $script:place + ' ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)); if ($Number -and $script:box) { Show-Number } else { $w.Close() } } else { [void]$e.Said.Focus() } })
$script:told = $false; $script:box = $null
function Show-Number {
  [Console]::Out.WriteLine($script:answer); [Console]::Out.Flush(); $script:told = $true; $e.Entry.Visibility = 'Collapsed'; $e.Pane.Visibility = 'Collapsed'
  $b = New-Object Windows.Controls.Border; $b.Width = 46; $b.Height = 46; $b.CornerRadius = 23; $b.BorderThickness = 3; $b.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'fill'); $b.BorderBrush = [Windows.Media.Brushes]::White; $b.HorizontalAlignment = 'Left'; $b.VerticalAlignment = 'Top'; $b.Margin = New-Object Windows.Thickness ([Math]::Max(4, $script:box.X - 23)), ([Math]::Max(4, $script:box.Y - 23)), 0, 0
  $n = New-Object Windows.Controls.TextBlock; $n.Text = "$Number"; $n.FontSize = 21; $n.FontWeight = 'Bold'; $n.HorizontalAlignment = 'Center'; $n.VerticalAlignment = 'Center'; $n.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'onfill'); $b.Child = $n; [void]$e.Root.Children.Add($b)
  $script:hold = New-Object Windows.Threading.DispatcherTimer; $script:hold.Interval = [TimeSpan]::FromMilliseconds(1100); $script:hold.Add_Tick({ $script:hold.Stop(); $w.Close() }); $script:hold.Start()
}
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
    $k = [Math]::Min(1.0, 1200 / $W0); $v = New-Object Windows.Media.DrawingVisual; $dc = $v.RenderOpen(); $dc.PushTransform((New-Object Windows.Media.ScaleTransform $k, $k)); $dc.DrawRectangle((New-Object Windows.Media.VisualBrush $e.Root), $null, (New-Object Windows.Rect 0, 0, $W0, $H0)); $dc.Close()
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($W0 * $k)), ([int]($H0 * $k)), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32); $bmp.Render($v); $png = New-Object Windows.Media.Imaging.PngBitmapEncoder; $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp)); $f = [IO.File]::Create($Save); $png.Save($f); $f.Dispose()
  }
  if ($Ask64) { $script:place = $script:answer; $script:answer = 'cancel'; $script:box = New-Object Windows.Rect $x1, $y1, ($x2 - $x1), ($y2 - $y1); Start-Writing (New-Object Windows.Rect $x1, $y1, ($x2 - $x1), ($y2 - $y1)) } else { $w.Close() }
})
$script:end = (Get-Date).AddSeconds($Seconds); $tick = New-Object Windows.Threading.DispatcherTimer; $tick.Interval = [TimeSpan]::FromMilliseconds(250)
$show = { $s = [Math]::Ceiling(($script:end - (Get-Date)).TotalSeconds); if ($s -le 0 -and -not $script:from) { $script:answer = 'timeout'; $w.Close() } else { $e.Note.Text = $count -f $Minutes, [Math]::Max(0, $s) } }
$tick.Add_Tick($show); & $show; $tick.Start()
[void]$w.ShowDialog(); $tick.Stop(); if ($script:glass) { $script:glass.Stop() }
if (-not $script:told) { Write-Output $script:answer }
