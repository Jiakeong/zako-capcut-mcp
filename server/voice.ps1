# Under it hangs a card with what the user said, what Zako is doing and its answer ("c" in the file); that one stays some seconds longer than the sign.
# What it shows comes from the file $Sign: {"s": state, "t": text, "b": [[action, label], ...]}. A pressed button goes to $Sign.act, a close to $Sign.stop.
param([string]$Sign, [string]$Shot = '', [string]$Skin = 'amber')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
. "$PSScriptRoot\skin.ps1"
Add-Type 'using System; using System.Runtime.InteropServices; public static class Z { [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v); [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on); public static void Front(IntPtr h) { uint a = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), b = GetCurrentThreadId(); if (a != b) AttachThreadInput(b, a, true); SetForegroundWindow(h); if (a != b) AttachThreadInput(b, a, false); } }'
$cs = [IO.File]::ReadAllText("$PSScriptRoot\glass.cs"); $glassy = $true
try { Add-Type -TypeDefinition $cs -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml } catch { $glassy = $false }
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako voice" Width="1100" Height="240" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Grid x:Name="Root">
  <Rectangle x:Name="Pane" Fill="White"/>
  <Border x:Name="Plain" Visibility="Collapsed" Background="{DynamicResource card}" BorderBrush="{DynamicResource edge}" BorderThickness="2" CornerRadius="34" HorizontalAlignment="Center" VerticalAlignment="Center"/>
  <Grid x:Name="Body" Height="68" HorizontalAlignment="Center" VerticalAlignment="Center" Background="#01FFFFFF" Cursor="SizeAll" Opacity="0">
   <Canvas Width="34" Height="30" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="15,0,0,0" IsHitTestVisible="False"><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" x:Name="Eye" Fill="#2A2A2A"/><Path x:Name="Smile" Data="M6,16 C10,25 23,25 27,15" Stroke="#2A2A2A" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas>
   <StackPanel Orientation="Horizontal" Margin="88,0,16,0">
    <TextBlock x:Name="Words" Foreground="#2A2A2A" FontSize="17" FontWeight="SemiBold" MaxWidth="430" Margin="0,0,10,1" TextWrapping="Wrap" MaxHeight="48" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"><TextBlock.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="6" Opacity=".6" Color="White"/></TextBlock.Effect></TextBlock>
    <Border x:Name="Entry" Visibility="Collapsed" Width="380" Height="40" CornerRadius="20" Margin="0,0,8,0" BorderThickness="1.2" Background="#8CFFFFFF" VerticalAlignment="Center"><Grid><TextBlock x:Name="Hint" Margin="17,0,14,1" FontSize="15" Opacity=".65" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" IsHitTestVisible="False"/><TextBox x:Name="Said" Background="Transparent" BorderThickness="0" FontSize="16" Margin="13,0,12,1" MaxLength="600" VerticalContentAlignment="Center" Cursor="IBeam"/></Grid></Border>
    <StackPanel x:Name="Buttons" Orientation="Horizontal" VerticalAlignment="Center"/>
    <Border x:Name="Loud" Visibility="Collapsed" Width="30" Height="30" Margin="8,0,0,0" CornerRadius="15" Background="#59FFFFFF" Cursor="Hand" VerticalAlignment="Center"><Path x:Name="Horn" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <Border x:Name="Close" Width="30" Height="30" Margin="8,0,0,0" CornerRadius="15" Background="#59FFFFFF" Cursor="Hand" VerticalAlignment="Center"><Path x:Name="Cross" Data="M0,0 L9,9 M9,0 L0,9" Stroke="#2A2A2A" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   </StackPanel>
  </Grid>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pane', 'Plain', 'Body', 'Words', 'Buttons', 'Close', 'Eye', 'Smile', 'Cross', 'Entry', 'Hint', 'Said', 'Loud', 'Horn') { $e[$n] = $w.FindName($n) }
$brush = { param($c) New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($c)) }
if (-not [Windows.Media.RenderCapability]::IsPixelShaderVersionSupported(3, 0)) { $glassy = $false }
$glass = $null; if ($glassy) { try { $glass = New-Object Glass $w, $e.Pane; $glass.Content = $e.Body; $glass.Y = 120; $glass.LensR = 44 } catch { $glass = $null } }
Use-Skin $w $Skin; if ($glass) { Set-Glass $glass $Skin }
if (-not $glass) { $e.Pane.Visibility = 'Collapsed'; $e.Plain.Visibility = 'Visible'; $e.Body.Opacity = 1 }
$w.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; [void][Z]::SetWindowLong($h, -20, ([Z]::GetWindowLong($h, -20) -bor 0x08000080)); if ($glass) { $glass.Start($Shot, $false) } })
$e.Body.Add_SizeChanged({ if ($glass) { $glass.ToW = $e.Body.ActualWidth / 2; $glass.ToH = $e.Body.ActualHeight / 2 } else { $e.Plain.Width = $e.Body.ActualWidth; $e.Plain.Height = $e.Body.ActualHeight } })
$script:quit = $false; $script:leaving = $false; $script:done = $false; $script:up = $false; $script:said = -1000; $script:raw = ''; $script:state = ''
$clock = [Diagnostics.Stopwatch]::StartNew()
$area = [Windows.SystemParameters]::WorkArea
try { if ([IO.File]::Exists((Join-Path $env:TEMP 'zako-capcut-button.on'))) { Add-Type -AssemblyName System.Drawing, System.Windows.Forms; $p = [IO.File]::ReadAllText((Join-Path $env:USERPROFILE '.zako-capcut\button.txt')).Split(' '); $k = [Windows.Forms.Screen]::PrimaryScreen.Bounds.Width / [Windows.SystemParameters]::PrimaryScreenWidth; $a = [Windows.Forms.Screen]::FromPoint((New-Object Drawing.Point ([int](([double]$p[0] + 52) * $k)), ([int](([double]$p[1] + 52) * $k)))).WorkingArea; $area = New-Object Windows.Rect ($a.X / $k), ($a.Y / $k), ($a.Width / $k), ($a.Height / $k) } } catch { }
$w.Left = $area.X + ($area.Width - $w.Width) / 2; $w.Top = $area.Y - 52   # the window is larger than the sign, so that its light can fade out; the sign itself sits 34 below the edge
$leave = { if (-not $script:leaving) { $script:leaving = $true; if ($glass) { $glass.Leaving = $true }; $script:out = $clock.ElapsedMilliseconds + $(if ($glass) { 420 } else { 0 }) } }
$stop = { if (-not $script:done) { $script:done = $true; $script:quit = $true; try { [IO.File]::WriteAllText("$Sign.stop", '') } catch { } } }
$w.Add_Closed({ & $stop; if ($cw) { $cw.Close() } })
# The card: the user's words in full, a line for each step, then the answer.
$script:cardRaw = ''; $script:cardUp = $false; $script:cardShut = ''; $script:linger = $false
$cw = New-Object Windows.Window; $cw.Title = 'Zako words'; $cw.WindowStyle = 'None'; $cw.AllowsTransparency = $true; $cw.Background = [Windows.Media.Brushes]::Transparent; $cw.Topmost = $true; $cw.ShowInTaskbar = $false; $cw.ShowActivated = $false; $cw.ResizeMode = 'NoResize'; $cw.SizeToContent = 'WidthAndHeight'; $cw.FontFamily = $w.FontFamily; $cw.UseLayoutRounding = $true
$cb = New-Object Windows.Controls.Border; $cb.CornerRadius = 24; $cb.Margin = '26'; $cb.Padding = '24,16,20,18'; $cb.MinWidth = 300; $cb.MaxWidth = 600; $cb.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'card'); $cb.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty, 'line'); $cb.BorderThickness = 1
$cs1 = New-Object Windows.Media.Effects.DropShadowEffect; $cs1.BlurRadius = 24; $cs1.ShadowDepth = 3; $cs1.Opacity = 0.28; $cb.Effect = $cs1; $cg = New-Object Windows.Controls.StackPanel; $cb.Child = $cg; $cw.Content = $cb
$cw.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $cw).Handle; [void][Z]::SetWindowLong($h, -20, ([Z]::GetWindowLong($h, -20) -bor 0x08000080)) })
$cb.Cursor = 'Hand'; $cb.Add_MouseLeftButtonUp({ $script:cardShut = $script:cardRaw; Hide-Card })   # a press puts it away until there is something new
function Hide-Card { if ($script:cardUp) { $script:cardUp = $false; $cw.Hide() } }
function Place-Card { $cw.Left = $w.Left + ($w.Width - $cw.ActualWidth) / 2; $cw.Top = $w.Top + 120 + $(if ($glass) { 34 } else { 38 }) - 14 }
$cw.Add_SizeChanged({ Place-Card }); $w.Add_LocationChanged({ if ($script:cardUp) { Place-Card } })
function New-Words($s, $size, $brush, $bold) { $t = New-Object Windows.Controls.TextBlock; $t.Text = $s; $t.FontSize = $size; $t.TextWrapping = 'Wrap'; if ($bold) { $t.FontWeight = 'SemiBold' }; $t.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, $brush); $t }
function Show-Card($c) {
  $raw = $c | ConvertTo-Json -Compress -Depth 5; if ($raw -eq $script:cardRaw) { return }; $script:cardRaw = $raw; $cg.Children.Clear()
  if ($c.said) { [void]$cg.Children.Add((New-Words $c.you 13 'quiet' $false)); $s = New-Words ($c.said + $(if ($c.live) { ' ...' })) 19 'ink' $true; $s.Margin = '0,2,0,0'; $s.MaxHeight = 160; [void]$cg.Children.Add($s) }
  elseif ($c.you -and ($c.quick -or @($c.lines).Count)) { [void]$cg.Children.Add((New-Words $c.you $(if ($c.quick) { 13 } else { 17 }) $(if ($c.quick) { 'quiet' } else { 'ink' }) (-not $c.quick))) }
  if ($c.pic) {   # the marked place, so that it is clear which one was noted
    try { $i = New-Object Windows.Media.Imaging.BitmapImage; $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.CreateOptions = 'IgnoreImageCache'; $i.DecodePixelHeight = 260; $i.UriSource = [Uri]$c.pic; $i.EndInit(); $p = New-Object Windows.Controls.Border; $p.CornerRadius = 12; $p.Height = 130; $p.Width = [Math]::Min(420, 130 * $i.PixelWidth / $i.PixelHeight); $p.HorizontalAlignment = 'Left'; $p.Margin = '0,10,0,0'; $f = New-Object Windows.Media.ImageBrush $i; $f.Stretch = 'UniformToFill'; $p.Background = $f; [void]$cg.Children.Add($p) } catch { }
  }
  if ($c.quick) {
    $p = New-Object Windows.Controls.WrapPanel; $p.Margin = '-3,9,0,0'; [void]$cg.Children.Add($p)
    foreach ($q in $c.quick) { $b = New-Object Windows.Controls.Border; $b.CornerRadius = 15; $b.Padding = '14,6,14,7'; $b.Margin = '3'; $b.Cursor = 'Hand'; $b.Tag = [string]$q[0]; $b.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'line'); $b.Child = New-Words $q[1] 14.5 'ink' $true; $b.Add_MouseEnter({ $this.Opacity = 0.75 }); $b.Add_MouseLeave({ $this.Opacity = 1 }); $b.Add_MouseLeftButtonUp({ $_.Handled = $true; Send-Act $this.Tag }); [void]$p.Children.Add($b) }
  }
  foreach ($l in $c.lines) {
    if ($l[0] -in 'item', 'ask') { $q = New-Words $l[1] 16 'ink' ($l[0] -eq 'ask'); $q.Margin = '0,8,0,0'; [void]$cg.Children.Add($q); continue }
    $r = New-Object Windows.Controls.DockPanel; $r.Margin = '0,9,0,0'; $k = [string]$l[0]; $big = $k -in 'answer', 'bad'
    $m = New-Object Windows.Controls.Border; $m.Width = 18; $m.Height = 18; $m.CornerRadius = 9; $m.Margin = $(if ($big) { '0,3,10,0' } else { '0,1,10,0' }); $m.VerticalAlignment = 'Top'
    if ($k -in 'did', 'answer') { $m.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'fill'); $q = New-Object Windows.Shapes.Path; $q.Data = [Windows.Media.Geometry]::Parse('M0,4 L3,7 L9,0') }
    elseif ($k -in 'miss', 'bad') { $m.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'line'); $q = New-Object Windows.Shapes.Path; $q.Data = [Windows.Media.Geometry]::Parse('M0,0 L7,7 M7,0 L0,7') }
    else { $m.BorderThickness = 3; $m.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty, 'ring'); $q = $null; $a = New-Object Windows.Media.Animation.DoubleAnimation 1, 0.3, ([TimeSpan]::FromMilliseconds(600)); $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $m.BeginAnimation([Windows.UIElement]::OpacityProperty, $a) }
    if ($q) { $q.StrokeThickness = 1.8; $q.SetResourceReference([Windows.Shapes.Shape]::StrokeProperty, $(if ($k -in 'did', 'answer') { 'onfill' } else { 'ink' })); $q.HorizontalAlignment = 'Center'; $q.VerticalAlignment = 'Center'; $m.Child = $q }
    [void]$r.Children.Add($m); [void]$r.Children.Add((New-Words $l[1] $(if ($big) { 17 } else { 15 }) $(if ($k -in 'did', 'miss') { 'quiet' } else { 'ink' }) $big)); [void]$cg.Children.Add($r)
  }
  if ($raw -ne $script:cardShut -and $cg.Children.Count) { if (-not $script:cardUp) { $script:cardUp = $true; $cw.Show() }; Place-Card }
}
function Set-Horn($m) {
  $e.Loud.Visibility = if ($m) { 'Visible' } else { 'Collapsed' }; if (-not $m) { return }
  $e.Horn.Data = [Windows.Media.Geometry]::Parse($(if ($m -eq 1) { 'M0,4 L3,4 L7,0 L7,12 L3,8 L0,8 Z M10,3 C12,5 12,7 10,9' } else { 'M0,4 L3,4 L7,0 L7,12 L3,8 L0,8 Z M10,4 L14,8 M14,4 L10,8' })); $e.Loud.Opacity = if ($m -eq 1) { 1 } else { 0.75 }
}
$e.Loud.Add_MouseLeftButtonDown({ $_.Handled = $true })
$e.Loud.Add_MouseLeftButtonUp({ $_.Handled = $true; $script:horn = 3 - $script:horn; Set-Horn $script:horn; try { [IO.File]::WriteAllText("$Sign.mute", '') } catch { } }); $script:horn = 0
$e.Close.Add_MouseLeftButtonDown({ $_.Handled = $true })
$e.Close.Add_MouseLeftButtonUp({ $_.Handled = $true; & $stop; & $leave })
$e.Body.Add_MouseLeftButtonDown({ try { $w.DragMove() } catch { } })
$w.Add_ContentRendered({ $script:up = $true })
$script:dark = $false
function Set-ButtonInk($b) {
  $s = Get-Skin $Skin; $c = if ($b.Uid -eq 'main' -and ($s.dark -or -not $script:dark)) { "#$($s.main)", "#$($s.onmain)" } elseif ($b.Uid -eq 'main') { '#F2FFFFFF', '#2A2A2A' } elseif ($script:dark) { '#38FFFFFF', '#FFFFFF' } else { '#73FFFFFF', "#$($s.ink)" }
  $b.Background = & $brush $c[0]; $b.Child.Foreground = & $brush $c[1]
}
function Set-Ink {
  $ink = & $brush $(if ($script:dark) { '#FFFFFF' } else { "#$((Get-Skin $Skin).ink)" }); $e.Words.Foreground = $ink; $e.Eye.Fill = $ink; $e.Smile.Stroke = $ink; $e.Cross.Stroke = $ink; $e.Horn.Stroke = $ink; $e.Said.Foreground = $ink; $e.Said.CaretBrush = $ink; $e.Hint.Foreground = $ink; $e.Entry.Background = & $brush $(if ($script:dark) { '#30FFFFFF' } else { '#8CFFFFFF' }); $e.Entry.BorderBrush = & $brush $(if ($script:dark) { '#59FFFFFF' } else { '#402A2A2A' })
  $e.Words.Effect.Color = if ($script:dark) { [Windows.Media.Color]::FromRgb(30, 16, 6) } else { [Windows.Media.Colors]::White }
  $e.Close.Background = & $brush $(if ($script:dark) { '#33FFFFFF' } else { '#59FFFFFF' }); $e.Loud.Background = $e.Close.Background; foreach ($b in $e.Buttons.Children) { Set-ButtonInk $b }
}
function Add-Button($act, $label, $main) {
  $b = New-Object Windows.Controls.Border; $b.CornerRadius = 17; $b.Padding = '15,7,15,8'; $b.Margin = '3,0,3,0'; $b.Cursor = 'Hand'; $b.Tag = $act
  $t = New-Object Windows.Controls.TextBlock; $t.Text = $label; $t.FontSize = 15; $t.FontWeight = 'SemiBold'; $b.Child = $t; $b.Uid = if ($main) { 'main' } else { 'side' }; Set-ButtonInk $b
  $b.Add_MouseEnter({ $this.Opacity = 0.8 }); $b.Add_MouseLeave({ $this.Opacity = 1 }); $b.Add_MouseLeftButtonDown({ $_.Handled = $true })
  $b.Add_MouseLeftButtonUp({ $_.Handled = $true; if ($this.Tag -eq 'send') { Send-Said } else { Send-Act $this.Tag } })
  [void]$e.Buttons.Children.Add($b)
}
function Hwnd { (New-Object Windows.Interop.WindowInteropHelper $w).Handle }
function Send-Act([string]$s) { try { [IO.File]::WriteAllText("$Sign.act", $s) } catch { } }
function Send-Said { $s = $e.Said.Text.Trim(); if ($s) { Send-Act ('say ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s))) } }
$script:typing = $false; $script:before = [IntPtr]::Zero
function Set-Typing([bool]$on, $o) {
  if ($on -eq $script:typing) { return }; $script:typing = $on; $h = Hwnd; $style = [Z]::GetWindowLong($h, -20)
  if ($on) {
    $e.Words.Visibility = 'Collapsed'; $e.Entry.Visibility = 'Visible'; $e.Hint.Text = [string]$o.h; $e.Said.Text = [string]$o.t; $e.Said.CaretIndex = $e.Said.Text.Length
    $script:before = [Z]::GetForegroundWindow(); [void][Z]::SetWindowLong($h, -20, ($style -band (-bnot 0x08000000))); [Z]::Front($h); [void]$w.Activate(); [void]$e.Said.Focus(); [void][Windows.Input.Keyboard]::Focus($e.Said)
  } else {
    $e.Entry.Visibility = 'Collapsed'; $e.Words.Visibility = 'Visible'; $mine = [Z]::GetForegroundWindow() -eq $h; [void][Z]::SetWindowLong($h, -20, ($style -bor 0x08000000)); if ($mine -and $script:before -ne [IntPtr]::Zero) { [void][Z]::SetForegroundWindow($script:before) }
  }
}
$e.Said.Add_TextChanged({ $e.Hint.Visibility = if ($e.Said.Text) { 'Hidden' } else { 'Visible' }; if ($script:typing) { try { [IO.File]::WriteAllText("$Sign.typ", '') } catch { } } })
$e.Said.Add_PreviewKeyDown({ if ($_.Key -eq 'Return') { $_.Handled = $true; Send-Said } elseif ($_.Key -eq 'Escape') { $_.Handled = $true; & $stop; & $leave } })   # while an input method is composing, the key is not Return
function Read-Shared($f) { $s = New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite, Delete'; try { (New-Object IO.StreamReader $s, ([Text.Encoding]::UTF8)).ReadToEnd() } finally { $s.Dispose() } }
$level = 0.0
$tick = {
  $now = $clock.ElapsedMilliseconds
  if ($script:leaving) {
    if (-not $script:quit -and [IO.File]::Exists($Sign)) { $script:leaving = $false; $script:done = $false; $script:raw = ''; $script:linger = $false; $e.Root.Visibility = 'Visible'; if ($glass) { $glass.Leaving = $false } }   # wanted again after all
    else {
      if ($now -lt $script:out) { return }
      if ($script:cardUp -and -not $script:quit -and -not $script:linger) { $script:linger = $true; $script:out = $now + 9000; $e.Root.Visibility = 'Hidden'; return }   # the answer can still be read when the sign is gone
      if ($script:cardUp -and $script:linger -and $cw.IsMouseOver) { return }
      Hide-Card; $w.Close(); return
    }
  }
  try { $age = ((Get-Date) - [IO.File]::GetLastWriteTime($Sign)).TotalSeconds; $raw = Read-Shared $Sign } catch { if (-not [IO.File]::Exists($Sign)) { $script:done = $true; & $leave }; return }
  if ($raw -and $raw -ne $script:raw) {
    try { $o = $raw | ConvertFrom-Json } catch { return }   # caught half-written: the next look gets it
    $script:raw = $raw; if ($o.k -and $o.k -ne $Skin) { $script:Skin = [string]$o.k; Use-Skin $w $Skin; Use-Skin $cw $Skin; if ($glass) { Set-Glass $glass $Skin; $script:dark = $glass.Dark } else { $script:dark = (Get-Skin $Skin).dark }; Set-Ink }
    if ([int]$o.m -ne $script:horn -and -not [IO.File]::Exists("$Sign.mute")) { $script:horn = [int]$o.m; Set-Horn $script:horn }
    if ($o.c) { Show-Card $o.c } else { Hide-Card }; Set-Typing ($o.s -eq 'typing') $o; if ($o.s -ne 'typing') { $e.Words.Text = [string]$o.t }
    $script:state = $o.s; $e.Buttons.Children.Clear(); $i = 0; $e.Words.MaxWidth = $(if (@($o.b).Count -gt 4) { 300 } else { 430 }); foreach ($b in $o.b) { $i++; Add-Button $b[0] $b[1] ($i -eq @($o.b).Count -and $b[0] -ne 'write') }
  }
  if ($age -gt $(if ($script:state -eq 'working') { 240 } else { 6 }) ) { $script:done = $true; $script:quit = $true; & $leave; return }
  if ($script:up -and $now - $script:said -gt 400) { $script:said = $now; [void][Z]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), 0, 0, 0, 0, 0x13); try { [IO.File]::WriteAllText("$Sign.on", '') } catch { } }
  if ($glass -and $glass.Dark -ne $script:dark) { $script:dark = $glass.Dark; Set-Ink }
  $level = 0.0
  if ($script:state -eq 'listening') { try { $level = [double]::Parse((Read-Shared "$Sign.lvl"), [Globalization.CultureInfo]::InvariantCulture) } catch { } }
  elseif ($script:state -eq 'speaking') { $level = 0.3 + 0.3 * [Math]::Sin($now / 90.0) * [Math]::Sin($now / 370.0) } elseif ($script:state -in 'working', 'thinking') { $level = 0.25 + 0.25 * [Math]::Sin($now / 260.0) }
  if ($glass) { $glass.Loud = $level; $glass.Light = if ($script:state -in 'listening', 'speaking') { 0.9 } elseif ($script:state -in 'working', 'thinking') { 0.7 } else { 0.35 } }
  if ($Shot -and $now -gt 6000) { $script:done = $true; & $leave }   # for the tests: may be photographed for six seconds
}
if (-not $glass) { $script:dark = (Get-Skin $Skin).dark }; Set-Ink; Use-Skin $cw $Skin
& $tick
$t = New-Object Windows.Threading.DispatcherTimer ([Windows.Threading.DispatcherPriority]::Render); $t.Interval = [TimeSpan]::FromMilliseconds(33); $t.Add_Tick($tick); $t.Start()
try { [void]$w.ShowDialog() } catch [InvalidOperationException] { } finally { if ($glass) { $glass.Stop() }; Remove-Item -LiteralPath $(if ($script:quit -or $Shot) { "$Sign.on", "$Sign.act", "$Sign.typ", "$Sign.mute", $Sign } else { "$Sign.on", "$Sign.act", "$Sign.typ", "$Sign.mute" }) -Force -ErrorAction SilentlyContinue }   # already over before it could show
