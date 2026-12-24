# The floating button. The user edits by hand and presses it to hand over; a press while Zako is busy ends that, like the X on the sign. Drag moves it, a right-click has a menu.
# button.mjs runs it: it prints near, press, talk, mark, settings or stop, and reads one line of JSON for each change ({"s": state, "t": words for the bubble}).
# Every press is answered at once in a bubble next to the button, also when something is wrong.
param([string]$Node = 'node', [string]$Version = '', [string]$Settings = '', [switch]$Hosted, [string]$Shot = '')
$ErrorActionPreference = 'Stop'
if (-not $Hosted) { # started by hand, or by a shortcut made for an older version
  $main = @('server.mjs', 'zako-capcut-mcp.mjs') | ForEach-Object { Join-Path $PSScriptRoot $_ } | Where-Object { [IO.File]::Exists($_) } | Select-Object -First 1
  $i = New-Object Diagnostics.ProcessStartInfo $Node, "`"$main`" --button"; $i.UseShellExecute = $false; $i.CreateNoWindow = $true; [void][Diagnostics.Process]::Start($i); exit
}
Add-Type 'using System; using System.Collections.Concurrent; using System.Runtime.InteropServices; using System.Text; using System.Threading;
public static class B {
  public struct Pt { public int X, Y; }
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v); [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out Pt p); [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
  [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int n); [DllImport("kernel32.dll")] static extern bool PeekNamedPipe(IntPtr h, IntPtr b, int n, IntPtr r, out int have, IntPtr left); [DllImport("kernel32.dll")] static extern bool ReadFile(IntPtr h, byte[] b, int n, out int got, IntPtr o);
  public static readonly ConcurrentQueue<string> In = new ConcurrentQueue<string>(); public static volatile bool Ended;
  // A thread that waits inside a pipe read can block the loading of libraries elsewhere. So it looks first, and reads only what is there.
  public static void Read() {
    var t = new Thread(() => {
      IntPtr h = GetStdHandle(-10); int have, got; var rest = new StringBuilder(); var b = new byte[512];
      while (PeekNamedPipe(h, IntPtr.Zero, 0, IntPtr.Zero, out have, IntPtr.Zero)) {
        if (have == 0) { Thread.Sleep(40); continue; }
        if (!ReadFile(h, b, Math.Min(have, b.Length), out got, IntPtr.Zero) || got == 0) break;
        foreach (char c in Encoding.ASCII.GetString(b, 0, got)) if (c == (char)10) { In.Enqueue(rest.ToString()); rest.Clear(); } else rest.Append(c);
      }
      Ended = true;
    }); t.IsBackground = true; t.Start();
  }
}'
[B]::Read()
# One button for the whole computer. The same version already there: leave it. An older one is asked to go (it does when its file is gone), and this one takes its place.
$on = Join-Path $env:TEMP 'zako-capcut-button.on'; $keep = Join-Path $env:USERPROFILE '.zako-capcut\button.txt'
$lock = New-Object Threading.Mutex $false, 'ZakoCapcutButton'
if (-not $Shot) {
  $mine = $false; try { $mine = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
  if (-not $mine) {
    $there = ''; try { $there = [IO.File]::ReadAllText($on) } catch { }; if ($Version -and $there.EndsWith(" $Version")) { exit 0 }
    Remove-Item -LiteralPath $on -Force -ErrorAction SilentlyContinue; try { $mine = $lock.WaitOne(8000) } catch [Threading.AbandonedMutexException] { $mine = $true }
    if (-not $mine) { [Console]::Error.WriteLine('An older button did not go away.'); exit 1 }
  }
  [IO.File]::WriteAllText($on, "$PID $Version")
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako button" Width="160" Height="160" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize">
 <Grid x:Name="Orb" Width="64" Height="64" Cursor="Hand" RenderTransformOrigin=".5,.5" ToolTip="Zako">
  <Grid.RenderTransform><ScaleTransform x:Name="Size"/></Grid.RenderTransform>
  <Ellipse x:Name="Halo" Margin="-32" IsHitTestVisible="False"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#A8F9B84A" Offset=".48"/><GradientStop Color="#6EFAC255" Offset=".58"/><GradientStop Color="#34FBCF62" Offset=".70"/><GradientStop Color="#12FBDA70" Offset=".83"/><GradientStop Color="#04FBE07A" Offset=".93"/><GradientStop Color="#00FBE07A" Offset="1"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
  <Ellipse><Ellipse.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F2FFF6E2" Offset="0"/><GradientStop Color="#ECFFE3A8" Offset=".55"/><GradientStop Color="#F0FBD65A" Offset="1"/></LinearGradientBrush></Ellipse.Fill></Ellipse>
  <Ellipse Margin="6,30,6,4" IsHitTestVisible="False"><Ellipse.Fill><RadialGradientBrush GradientOrigin=".5,.95" Center=".5,.9" RadiusX=".55" RadiusY=".6"><GradientStop Color="#C0FFF3C4" Offset="0"/><GradientStop Color="#50FFE28A" Offset=".5"/><GradientStop Color="#00FFD75A" Offset="1"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
  <Ellipse StrokeThickness="3"><Ellipse.Stroke><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F6A630" Offset="0"/><GradientStop Color="#FBD04E" Offset="1"/></LinearGradientBrush></Ellipse.Stroke></Ellipse>
  <Path x:Name="Run" Data="M32,1.5 A30.5,30.5 0 0 1 62.5,32" Stroke="White" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0" IsHitTestVisible="False"><Path.RenderTransform><RotateTransform x:Name="Turn" CenterX="32" CenterY="32"/></Path.RenderTransform></Path>
  <Ellipse Margin="4.5" StrokeThickness="1.4"><Ellipse.Stroke><LinearGradientBrush StartPoint=".2,0" EndPoint=".8,1"><GradientStop Color="#F0FFFFFF" Offset="0"/><GradientStop Color="#10FFFFFF" Offset=".42"/><GradientStop Color="#10FFFFFF" Offset=".62"/><GradientStop Color="#B0FFFFFF" Offset="1"/></LinearGradientBrush></Ellipse.Stroke></Ellipse>
  <Path Data="M9,34 A23,23 0 0 1 24,10" Stroke="#B0FFFFFF" StrokeThickness="1.6" Margin="0"/><Path Data="M55,31 A23,23 0 0 1 40,54" Stroke="#80FFFFFF" StrokeThickness="1.6"/>
  <Ellipse Width="40" Height="19" VerticalAlignment="Top" Margin="0,6,0,0" IsHitTestVisible="False"><Ellipse.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#C8FFFFFF" Offset="0"/><GradientStop Color="#10FFFFFF" Offset="1"/></LinearGradientBrush></Ellipse.Fill></Ellipse>
  <Canvas Width="34" Height="30" IsHitTestVisible="False"><Canvas.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="7" Opacity="1" Color="White"/></Canvas.Effect><Ellipse Canvas.Left="7.4" Canvas.Top="1.4" Width="10.2" Height="10.2" Fill="#D8FFFFFF"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="#D8FFFFFF" StrokeThickness="6.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" Fill="#2A2A2A"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="#2A2A2A" StrokeThickness="3.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x)); $orb = $w.FindName('Orb'); $size = $w.FindName('Size'); $halo = $w.FindName('Halo'); $ring = $w.FindName('Run'); $turn = $w.FindName('Turn')
$area = [Windows.SystemParameters]::WorkArea; $w.Left = $area.Right - 140; $w.Top = $area.Bottom - 258   # the window is larger than the button, so that its light can fade out
try { $p = [IO.File]::ReadAllText($keep).Split(' '); $l = [double]$p[0]; $t0 = [double]$p[1]; $s = [Windows.SystemParameters]; if ($l -ge $s::VirtualScreenLeft -and $t0 -ge $s::VirtualScreenTop -and $l -le $s::VirtualScreenLeft + $s::VirtualScreenWidth - 80 -and $t0 -le $s::VirtualScreenTop + $s::VirtualScreenHeight - 80) { $w.Left = $l - 28; $w.Top = $t0 - 28 } } catch { }
$w.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; [void][B]::SetWindowLong($h, -20, ([B]::GetWindowLong($h, -20) -bor 0x08000080)) })
function Move-Size($to, $ms) { $a = New-Object Windows.Media.Animation.DoubleAnimation $to, ([TimeSpan]::FromMilliseconds($ms)); $f = New-Object Windows.Media.Animation.ElasticEase; $f.Oscillations = 1; $f.Springiness = 5; $a.EasingFunction = $f; $size.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty, $a); $size.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty, $a) }
function Set-Pulse($run) { if ($run) { $r = New-Object Windows.Media.Animation.DoubleAnimation 0, 360, ([TimeSpan]::FromMilliseconds(1100)); $r.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $turn.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $r); $ring.Opacity = 0.95; $a = New-Object Windows.Media.Animation.DoubleAnimation 1, 0.35, ([TimeSpan]::FromMilliseconds(700)); $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, 20); $halo.BeginAnimation([Windows.UIElement]::OpacityProperty, $a) } else { $halo.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $halo.Opacity = 0.8; $turn.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $null); $ring.Opacity = 0 } }
# The bubble next to the button.
$bubble = New-Object Windows.Controls.Primitives.Popup; $bubble.PlacementTarget = $orb; $bubble.Placement = 'Left'; $bubble.HorizontalOffset = -10; $bubble.VerticalOffset = 6; $bubble.AllowsTransparency = $true; $bubble.StaysOpen = $true; $bubble.PopupAnimation = 'Fade'
$card = New-Object Windows.Controls.Border; $card.CornerRadius = 16; $card.Padding = '16,10,16,11'; $card.Margin = '8'; $card.MaxWidth = 300; $card.Background = [Windows.Media.Brushes]::White; $card.BorderThickness = 1.5; $card.BorderBrush = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(248, 190, 72))
$words = New-Object Windows.Controls.TextBlock; $words.FontSize = 14.5; $words.FontWeight = 'SemiBold'; $words.TextWrapping = 'Wrap'; $words.FontFamily = New-Object Windows.Media.FontFamily 'Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI'; $words.Foreground = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(42, 42, 42)); $card.Child = $words; $bubble.Child = $card
$card.Add_MouseLeftButtonUp({ $bubble.IsOpen = $false })
$clock = [Diagnostics.Stopwatch]::StartNew(); $script:gone = 0
function Show-Words([string]$t, [int]$ms) { if ($t) { $words.Text = $t; $bubble.IsOpen = $false; $bubble.IsOpen = $true; $script:gone = $clock.ElapsedMilliseconds + $ms } else { $bubble.IsOpen = $false } }
function Say([string]$s) { try { [Console]::Out.WriteLine($s); [Console]::Out.Flush() } catch { } }
# English, or Chinese when that is chosen in the panel; looked up again when the settings change. Chinese stands here as codes, so that this file reads the same in every Windows language.
$script:read = [DateTime]::MinValue; $menu = New-Object Windows.Controls.ContextMenu
function Read-Language {
  $d = [DateTime]::MinValue; try { if ($Settings) { $d = [IO.File]::GetLastWriteTimeUtc($Settings) } } catch { }; if ($script:t -and $d -eq $script:read) { return }
  $l = 'en'; try { $l = ([IO.File]::ReadAllText($Settings) | ConvertFrom-Json).language } catch { }; $script:read = $d
  $script:t = if ($l -eq 'zh') { '{"ready": "\u6536\u5230\uff0c\u6b63\u5728\u51c6\u5907\u2026", "still": "\u8fd8\u5728\u51c6\u5907\uff0c\u7b2c\u4e00\u6b21\u8981\u7b49\u51e0\u79d2\u2026", "stop": "\u597d\uff0c\u505c\u4e86", "dead": "\u6211\u65ad\u7ebf\u4e86\u3002\u8bf7\u5728 Claude \u8bb2\u4e00\u53e5\u300c\u6253\u5f00 Zako \u6309\u94ae\u300d\u3002", "talk": "\u8bb2\u8bdd", "mark": "\u6807\u8bb0\u8981\u6539\u7684\u5730\u65b9", "settings": "\u8bbe\u7f6e", "close": "\u6536\u8d77\u6765"}' | ConvertFrom-Json } else { '{"ready": "Got it, getting ready...", "still": "Still getting ready. The first time takes a few seconds...", "stop": "OK, stopped", "dead": "I lost my connection. Ask Claude to show the Zako button again.", "talk": "Talk", "mark": "Mark what should change", "settings": "Settings", "close": "Put away"}' | ConvertFrom-Json }
  foreach ($m in $menu.Items) { $m.Header = $script:t.($m.Tag) }
}
Read-Language
Set-Pulse $false; $script:state = 'idle'; $script:since = [Diagnostics.Stopwatch]::StartNew(); $script:warm = -999999
# A press is answered here, at once; what follows comes from button.mjs.
function Switch-Talk([string]$mode = 'press') {
  if ([B]::Ended) { Show-Words $script:t.dead 9000; return }
  if ($script:state -in 'idle', 'bad') { $script:state = 'ready'; Set-Pulse $true; Show-Words $script:t.ready 60000; Say $mode }
  elseif ($script:state -eq 'ready') { Show-Words $script:t.still 60000 } # an impatient second press must not end what has just begun
  else { Show-Words $script:t.stop 1500; Say 'stop' }
}
$orb.Add_MouseEnter({ Move-Size 1.1 350; if ($script:state -eq 'idle' -and $clock.ElapsedMilliseconds - $script:warm -gt 60000) { $script:warm = $clock.ElapsedMilliseconds; Say 'near' } }); $orb.Add_MouseLeave({ Move-Size 1 350 })
$orb.Add_MouseLeftButtonDown({
  $l = $w.Left; $t0 = $w.Top; Move-Size 0.88 120; try { $w.DragMove() } catch { }; Move-Size 1.1 450
  # A hand that moves a little while pressing still means a press.
  if ([Math]::Abs($w.Left - $l) + [Math]::Abs($w.Top - $t0) -gt 12) { try { [void][IO.Directory]::CreateDirectory((Split-Path $keep)); [IO.File]::WriteAllText($keep, "$([int]$w.Left + 28) $([int]$w.Top + 28)") } catch { } }
  elseif ($script:since.ElapsedMilliseconds -gt 300) { $script:since.Restart(); Switch-Talk }
})
foreach ($k in 'mark', 'talk', 'settings', 'close') { $m = New-Object Windows.Controls.MenuItem; $m.Tag = $k; $m.Header = $script:t.$k; $m.Add_Click({ if ($this.Tag -eq 'close') { $w.Close() } elseif ($this.Tag -eq 'settings') { Say 'settings' } elseif ($script:state -in 'idle', 'bad') { Switch-Talk $this.Tag } }); [void]$menu.Items.Add($m) }
$orb.ContextMenu = $menu
$c = New-Object Windows.Threading.DispatcherTimer; $c.Interval = [TimeSpan]::FromMilliseconds(100); $script:slow = 0
$c.Add_Tick({
  $line = $null
  while ([B]::In.TryDequeue([ref]$line)) {
    try { $o = $line | ConvertFrom-Json } catch { continue }
    if ($o.s -eq 'bye') { $w.Close(); return }
    $script:state = [string]$o.s; Set-Pulse ($script:state -notin 'idle', 'bad')
    if ($script:state -eq 'idle') { if ($words.Text -ne $script:t.stop) { Show-Words '' 0 } } elseif ($script:state -eq 'bad') { Show-Words $o.t 14000 } elseif ($script:state -eq 'listen') { Show-Words $o.t 2500 } else { Show-Words $o.t 60000 }
  }
  if ($bubble.IsOpen -and $clock.ElapsedMilliseconds -gt $script:gone) { $bubble.IsOpen = $false }
  # This window never becomes the active one, so Windows does not close its menu by itself after a click elsewhere.
  if ($menu.IsOpen -and ([B]::GetAsyncKeyState(1) -band 0x8000)) { try { $p = New-Object B+Pt; [void][B]::GetCursorPos([ref]$p); $a = $menu.PointToScreen((New-Object Windows.Point 0, 0)); $z = $menu.PointToScreen((New-Object Windows.Point $menu.ActualWidth, $menu.ActualHeight)); if ($p.X -lt $a.X -or $p.Y -lt $a.Y -or $p.X -gt $z.X -or $p.Y -gt $z.Y) { $menu.IsOpen = $false } } catch { } }
  if ((++$script:slow) % 7) { return }
  Read-Language
  if (-not $Shot -and -not [IO.File]::Exists($on)) { $w.Close(); return }
  if ([B]::Ended) { # what runs the button is gone
    if ($script:state -ne 'idle') { $script:state = 'idle'; Set-Pulse $false; Show-Words $script:t.dead 9000 } elseif (-not $bubble.IsOpen) { $w.Close(); return }
  }
  [void][B]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), 0, 0, 0, 0, 0x13)
  # For the tests: a press whenever the file $Shot appears.
  if ($Shot -and [IO.File]::Exists($Shot)) { [IO.File]::Delete($Shot); $a = New-Object Windows.Input.MouseButtonEventArgs ([Windows.Input.Mouse]::PrimaryDevice), 0, 'Left'; $a.RoutedEvent = [Windows.UIElement]::MouseLeftButtonDownEvent; $orb.RaiseEvent($a) }
}); $c.Start()
try { [void]$w.ShowDialog() } finally { if (-not $Shot) { try { if ([IO.File]::ReadAllText($on).StartsWith("$PID ")) { [IO.File]::Delete($on) } } catch { }; $lock.ReleaseMutex() } }
