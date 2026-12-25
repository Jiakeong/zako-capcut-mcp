# button.mjs runs it: it prints near, panel, talk, type, mark, send, guide, settings or stop, and reads one line of JSON for each change ({"s": state, "t": words for the bubble}).
param([string]$Node = 'node', [string]$Version = '', [string]$Settings = '', [switch]$Hosted, [switch]$Quiet, [string]$Shot = '')
$ErrorActionPreference = 'Stop'
if (-not $Hosted) { # started by hand, or by a shortcut made for an older version
  $main = @('server.mjs', 'zako-capcut-mcp.mjs') | ForEach-Object { Join-Path $PSScriptRoot $_ } | Where-Object { [IO.File]::Exists($_) } | Select-Object -First 1
  $i = New-Object Diagnostics.ProcessStartInfo $Node, "`"$main`" --button$(if ($Quiet) { ' --quiet' })"; $i.UseShellExecute = $false; $i.CreateNoWindow = $true; [void][Diagnostics.Process]::Start($i); exit
}
Add-Type 'using System; using System.Collections.Concurrent; using System.Runtime.InteropServices; using System.Text; using System.Threading;
public static class B {
  public struct Pt { public int X, Y; }
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v); [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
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
$on = Join-Path $env:TEMP 'zako-capcut-button.on'; $halt = Join-Path $env:TEMP 'zako-capcut-button.stop'; $keep = Join-Path $env:USERPROFILE '.zako-capcut\button.txt'
$lock = New-Object Threading.Mutex $false, 'ZakoCapcutButton'
if (-not $Shot) {
  $mine = $false; try { $mine = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
  if (-not $mine) {
    $there = ''; try { $there = [IO.File]::ReadAllText($on) } catch { }; if ($Version -and $there.EndsWith(" $Version")) { if (-not $Quiet) { [IO.File]::WriteAllText("$on.show", '') }; exit 0 }
    Remove-Item -LiteralPath $on -Force -ErrorAction SilentlyContinue; try { $mine = $lock.WaitOne(8000) } catch [Threading.AbandonedMutexException] { $mine = $true }
    if (-not $mine) { [Console]::Error.WriteLine('An older button did not go away.'); exit 1 }
  }
  [IO.File]::WriteAllText($on, "$PID $Version")
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
. "$PSScriptRoot\skin.ps1"
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako button" Width="160" Height="160" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize">
 <Grid x:Name="Orb" Width="64" Height="64" Cursor="Hand" RenderTransformOrigin=".5,.5" ToolTip="Zako">
  <Grid.RenderTransform><ScaleTransform x:Name="Size"/></Grid.RenderTransform>
  <Ellipse x:Name="Halo" Margin="-32" IsHitTestVisible="False" Fill="{DynamicResource halo}"/>
  <Ellipse Fill="{DynamicResource ball}"/>
  <Ellipse Margin="6,30,6,4" IsHitTestVisible="False" Fill="{DynamicResource pool}"/>
  <Ellipse StrokeThickness="3" Stroke="{DynamicResource ring}"/>
  <Path x:Name="Run" Data="M32,1.5 A30.5,30.5 0 0 1 62.5,32" Stroke="White" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0" IsHitTestVisible="False"><Path.RenderTransform><RotateTransform x:Name="Turn" CenterX="32" CenterY="32"/></Path.RenderTransform></Path>
  <Ellipse Margin="4.5" StrokeThickness="1.4" Stroke="{DynamicResource rim}"/>
  <Path Data="M9,34 A23,23 0 0 1 24,10" Stroke="#B0FFFFFF" StrokeThickness="1.6" Margin="0"/><Path Data="M55,31 A23,23 0 0 1 40,54" Stroke="#80FFFFFF" StrokeThickness="1.6"/>
  <Ellipse Width="40" Height="19" VerticalAlignment="Top" Margin="0,6,0,0" IsHitTestVisible="False" Fill="{DynamicResource gleam}"/>
  <Canvas Width="34" Height="30" IsHitTestVisible="False"><Ellipse Canvas.Left="7.4" Canvas.Top="1.4" Width="10.2" Height="10.2" Fill="{DynamicResource back}"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="{DynamicResource back}" StrokeThickness="6.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" Fill="{DynamicResource face}"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="{DynamicResource face}" StrokeThickness="3.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x)); $orb = $w.FindName('Orb'); $size = $w.FindName('Size'); $halo = $w.FindName('Halo'); $ring = $w.FindName('Run'); $turn = $w.FindName('Turn')
$area = [Windows.SystemParameters]::WorkArea; $w.Left = $area.Right - 140; $w.Top = $area.Bottom - 258   # the window is larger than the button, so that its light can fade out
try { $p = [IO.File]::ReadAllText($keep).Split(' '); $l = [double]$p[0]; $t0 = [double]$p[1]; $s = [Windows.SystemParameters]; if ($l -ge $s::VirtualScreenLeft -and $t0 -ge $s::VirtualScreenTop -and $l -le $s::VirtualScreenLeft + $s::VirtualScreenWidth - 80 -and $t0 -le $s::VirtualScreenTop + $s::VirtualScreenHeight - 80) { $w.Left = $l - 28; $w.Top = $t0 - 28 } } catch { }
$w.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; [void][B]::SetWindowLong($h, -20, ([B]::GetWindowLong($h, -20) -bor 0x08000080)) })
function Move-Size($to, $ms) { $a = New-Object Windows.Media.Animation.DoubleAnimation $to, ([TimeSpan]::FromMilliseconds($ms)); $f = New-Object Windows.Media.Animation.ElasticEase; $f.Oscillations = 1; $f.Springiness = 5; $a.EasingFunction = $f; $size.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty, $a); $size.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty, $a) }
function Set-Pulse($run) { if ($run) { $r = New-Object Windows.Media.Animation.DoubleAnimation 0, 360, ([TimeSpan]::FromMilliseconds(1100)); $r.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $turn.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $r); $ring.Opacity = 0.95; $a = New-Object Windows.Media.Animation.DoubleAnimation 1, 0.35, ([TimeSpan]::FromMilliseconds(700)); $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, 20); $halo.BeginAnimation([Windows.UIElement]::OpacityProperty, $a) } else { $halo.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $halo.Opacity = 0.8; $turn.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $null); $ring.Opacity = 0 } }
$bubble = New-Object Windows.Controls.Primitives.Popup; $bubble.PlacementTarget = $orb; $bubble.Placement = 'Left'; $bubble.HorizontalOffset = -10; $bubble.VerticalOffset = 6; $bubble.AllowsTransparency = $true; $bubble.StaysOpen = $true; $bubble.PopupAnimation = 'Fade'
$card = New-Object Windows.Controls.Border; $card.CornerRadius = 16; $card.Padding = '16,10,16,11'; $card.Margin = '8'; $card.MaxWidth = 300; $card.BorderThickness = 1.5
$words = New-Object Windows.Controls.TextBlock; $words.FontSize = 14.5; $words.FontWeight = 'SemiBold'; $words.TextWrapping = 'Wrap'; $words.FontFamily = New-Object Windows.Media.FontFamily 'Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI'; $card.Child = $words; $bubble.Child = $card
$card.Add_MouseLeftButtonUp({ $bubble.IsOpen = $false })
$clock = [Diagnostics.Stopwatch]::StartNew(); $script:gone = 0
function Show-Words([string]$t, [int]$ms) { if ($t) { $words.Text = $t; $bubble.IsOpen = $false; $bubble.IsOpen = $true; $script:gone = $clock.ElapsedMilliseconds + $ms } else { $bubble.IsOpen = $false } }
function Say([string]$s) { try { [Console]::Out.WriteLine($s); [Console]::Out.Flush() } catch { } }
$script:read = [DateTime]::MinValue; $menu = New-Object Windows.Controls.ContextMenu
function Read-Language {
  $d = [DateTime]::MinValue; try { if ($Settings) { $d = [IO.File]::GetLastWriteTimeUtc($Settings) } } catch { }; if ($script:t -and $d -eq $script:read) { return }
  $script:press = @{ one = 'panel'; two = 'none'; three = 'none'; long = 'choose' }; $l = 'en'; $k = 'amber'; try { $o = [IO.File]::ReadAllText($Settings) | ConvertFrom-Json; $l = $o.language; if ($o.skin) { $k = [string]$o.skin }; foreach ($q in 'one', 'two', 'three', 'long') { if ($o.press.$q -and ($q -ne 'long' -or $o.press.v18 -or $o.press.$q -ne 'talk')) { $script:press[$q] = [string]$o.press.$q } } } catch { }; $script:read = $d
  if ($k -ne $script:skin) { $script:skin = $k; Use-Skin $w $k; $r = $w.Resources; $card.Background = $r['tip']; $card.BorderBrush = $r['edge']; $words.Foreground = $r['ink']; $menu.Background = $r['card']; $menu.Foreground = $r['ink'] }
  $script:t = if ($l -eq 'zh') { '{"ready": "\u6536\u5230\uff0c\u6b63\u5728\u51c6\u5907\u2026", "still": "\u8fd8\u5728\u51c6\u5907\uff0c\u7b2c\u4e00\u6b21\u8981\u7b49\u51e0\u79d2\u2026", "stop": "\u597d\uff0c\u505c\u4e86", "dead": "\u6211\u65ad\u7ebf\u4e86\u3002\u8bf7\u5728 Claude \u8bb2\u4e00\u53e5\u300c\u6253\u5f00 Zako \u6309\u94ae\u300d\u3002", "talk": "\u8bb2\u8bdd", "type": "\u6253\u5b57", "mark": "\u6807\u8bb0\u8981\u6539\u7684\u5730\u65b9", "guide": "\u5e26\u6211\u505a", "settings": "\u8bbe\u7f6e", "close": "\u6536\u8d77\u6765\uff08\u53f3\u4e0b\u89d2\u5c0f\u56fe\u6807\u53ef\u4ee5\u627e\u56de\uff09", "panel": "\u6253\u5f00\u9762\u677f", "halt": "\u505c\u6b62\u73b0\u5728\u7684\u5de5\u4f5c", "show": "\u663e\u793a\u60ac\u6d6e\u6309\u94ae", "quit": "\u5173\u6389 Zako \u6309\u94ae", "open": "\u6b63\u5728\u6253\u5f00\u9762\u677f\u2026", "busy": "Zako \u8fd8\u5728\u505a\u3002\u8981\u505c\u7684\u8bdd\uff0c\u53f3\u952e\u70b9\u6211\uff0c\u6309\u300c\u505c\u6b62\u300d\u3002", "tip": "Zako", "acts": {"choose": "\u51fa\u73b0\u9009\u62e9", "panel": "\u6253\u5f00\u9762\u677f", "mark": "\u6807\u8bb0", "talk": "\u8bb2\u8bdd", "type": "\u6253\u5b57"}, "ways": {"one": "\u70b9\u4e00\u4e0b", "two": "\u70b9\u4e24\u4e0b", "three": "\u70b9\u4e09\u4e0b", "long": "\u957f\u6309"}, "join": "\uff0c", "left": "\u4e0a\u6b21\u8fd8\u6709 {0} \u6761\u672a\u9001\u51fa\u3002\u70b9\u6211\u5c31\u770b\u5f97\u5230\u3002", "bye": "\u8fd8\u6709 {0} \u6761\u8981\u6539\u7684\u5730\u65b9\u672a\u9001\u51fa\u3002\u5b83\u4eec\u4f1a\u7559\u5728\u8fd9\u53f0\u7535\u8111\uff0c\u4e0b\u6b21\u6253\u5f00\u8fd8\u5728\u3002\n\n\u662f = \u73b0\u5728\u9001\u51fa\n\u5426 = \u7559\u7740\uff0c\u5173\u6389\u6309\u94ae\n\u53d6\u6d88 = \u4e0d\u5173"}' | ConvertFrom-Json } else { '{"ready": "Got it, getting ready...", "still": "Still getting ready. The first time takes a few seconds...", "stop": "OK, stopped", "dead": "I lost my connection. Ask Claude to show the Zako button again.", "talk": "Talk", "type": "Type", "mark": "Mark what should change", "guide": "Show me how", "settings": "Settings", "close": "Put away (find it next to the clock)", "panel": "Open the panel", "halt": "Stop what it is doing", "show": "Show the floating button", "quit": "Close the Zako button", "open": "Opening the panel...", "busy": "Zako is still working. To stop it, right-click me and choose Stop.", "tip": "Zako", "acts": {"choose": "choices", "panel": "opens the panel", "mark": "marks a place", "talk": "talks", "type": "types"}, "ways": {"one": "One press", "two": "two presses", "three": "three presses", "long": "holding"}, "join": ", ", "left": "{0} changes from last time are not sent yet. Press me to see them.", "bye": "{0} changes are not sent yet. They stay on this computer until next time.\n\nYes = send them now\nNo = keep them and close the button\nCancel = do not close"}' | ConvertFrom-Json }
  foreach ($m in $menu.Items) { $m.Header = $script:t.($m.Tag) }
  $orb.ToolTip = (@(foreach ($q in 'one', 'two', 'three', 'long') { if ($script:press[$q] -ne 'none') { $script:t.ways.$q + $(if ($l -eq 'en') { ' ' }) + $script:t.acts.($script:press[$q]) } }) -join $script:t.join)
  if ($script:tray) { foreach ($m in $script:tray.ContextMenuStrip.Items) { $m.Text = $script:t.($m.Tag) } }
}
Read-Language
Set-Pulse $false; $script:show = 0; $script:state = 'idle'; $script:since = [Diagnostics.Stopwatch]::StartNew(); $script:warm = -999999
function Switch-Talk([string]$mode = 'press') {
  if ([B]::Ended) { Show-Words $script:t.dead 9000; return }
  if ($script:state -in 'idle', 'bad') { $script:state = 'ready'; Set-Pulse $true; Show-Words $script:t.ready 60000; Say $mode }
  elseif ($mode -like 'send*') { Say $mode; Show-Words $script:t.busy 6000 }   # it puts them back on the list
  elseif ($script:state -eq 'ready') { Show-Words $script:t.still 60000 }
  else { Show-Words $script:t.busy 6000 }   # never stops, never loses anything
}
function Stop-Work { try { [IO.File]::WriteAllText($halt, '') } catch { }; Show-Words $script:t.stop 1500; Say 'stop' } # the file counts even while the program behind is busy
$panel = Join-Path $env:TEMP 'zako-capcut-guide.json'
function Switch-Panel([switch]$Open) {
  $h = [B]::FindWindow($null, 'Zako'); $there = $h -ne [IntPtr]::Zero
  if ($there -and [B]::IsWindowVisible($h) -and -not [B]::IsIconic($h) -and -not $Open) { try { [IO.File]::WriteAllText("$panel.hide", '') } catch { } }
  elseif ($there) { try { [IO.File]::WriteAllText("$panel.show", '') } catch { } }
  elseif ([B]::Ended) { Show-Words $script:t.dead 9000 } else { if ($script:state -in 'idle', 'bad') { Show-Words $script:t.open 5000 }; Say 'panel' }
}
function Do-Press([string]$which) { try { [IO.File]::WriteAllText("$on.used", $which) } catch { }; $a = $script:press[$which]; if ($a -eq 'panel') { Switch-Panel } elseif ($a -ne 'none') { Switch-Talk $a } }
$orb.Add_MouseEnter({ Move-Size 1.1 350; if ($script:state -eq 'idle' -and $clock.ElapsedMilliseconds - $script:warm -gt 60000) { $script:warm = $clock.ElapsedMilliseconds; Say 'near' } }); $orb.Add_MouseLeave({ Move-Size 1 350 })
$script:down = $false; $script:drag = $false; $script:held = $false; $script:count = 0; $script:at = New-Object B+Pt
$hold = New-Object Windows.Threading.DispatcherTimer; $hold.Interval = [TimeSpan]::FromMilliseconds(550); $hold.Add_Tick({ $hold.Stop(); if ($script:down -and -not $script:drag -and $script:press.long -ne 'none') { $script:held = $true; Move-Size 1.15 200; Do-Press 'long' } })
$more = New-Object Windows.Threading.DispatcherTimer; $more.Interval = [TimeSpan]::FromMilliseconds(320); $more.Add_Tick({ $more.Stop(); $n = $script:count; $script:count = 0; Do-Press $(if ($n -ge 3 -and $script:press.three -ne 'none') { 'three' } elseif ($n -ge 2 -and $script:press.two -ne 'none') { 'two' } else { 'one' }) })
$orb.Add_MouseLeftButtonDown({ $script:down = $true; $script:drag = $false; $script:held = $false; [void][B]::GetCursorPos([ref]$script:at); $script:from = @($w.Left, $w.Top); Move-Size 0.88 120; [void]$orb.CaptureMouse(); $hold.Stop(); $hold.Start() })
$orb.Add_MouseMove({
  if (-not $script:down) { return }; $p = New-Object B+Pt; [void][B]::GetCursorPos([ref]$p); $x = $p.X - $script:at.X; $y = $p.Y - $script:at.Y
  if (-not $script:drag -and [Math]::Abs($x) + [Math]::Abs($y) -lt 12) { return }   # a hand that moves a little while pressing still means a press
  if ($script:held) { return }; $script:drag = $true; $s = [Windows.PresentationSource]::FromVisual($w); $m = if ($s) { $s.CompositionTarget.TransformFromDevice } else { [Windows.Media.Matrix]::Identity }
  $w.Left = $script:from[0] + $x * $m.M11; $w.Top = $script:from[1] + $y * $m.M22
})
$orb.Add_MouseLeftButtonUp({
  if (-not $script:down) { return }; $script:down = $false; $hold.Stop(); $orb.ReleaseMouseCapture(); Move-Size 1.1 450
  if ($script:drag) { try { [void][IO.Directory]::CreateDirectory((Split-Path $keep)); [IO.File]::WriteAllText($keep, "$([int]$w.Left + 28) $([int]$w.Top + 28)") } catch { } }
  elseif (-not $script:held) { $script:count++; $more.Stop(); if ($script:press.two -eq 'none' -and $script:press.three -eq 'none') { $script:count = 0; Do-Press 'one' } else { $more.Start() } }
})
$orb.Add_LostMouseCapture({ $script:down = $false; $hold.Stop() })
function Count-Notes { $n = 0; try { if ($Settings) { foreach ($f in [IO.Directory]::GetFiles([IO.Path]::Combine([IO.Path]::GetDirectoryName($Settings), 'notes'), '*.json')) { if ([IO.File]::ReadAllText($f).Contains('"state":"open"')) { $n++ } } } } catch { }; $n }
function Close-All { $n = Count-Notes; if ($n -and -not [B]::Ended) { $a = [Windows.MessageBox]::Show(($script:t.bye -f $n), 'Zako', 'YesNoCancel', 'Question', 'No'); if ($a -eq 'Yes') { $script:hidden = $false; $w.Show(); Switch-Talk 'send'; return }; if ($a -ne 'No') { return } }; $w.Close() }
function Use-Menu([string]$k) {
  if ($k -eq 'close') { $script:hidden = $true; $bubble.IsOpen = $false; $w.Hide() } elseif ($k -eq 'quit') { Close-All } elseif ($k -eq 'show') { $script:hidden = $false; $w.Show() } elseif ($k -eq 'panel') { Switch-Panel -Open }
  elseif ($k -eq 'halt') { if ($script:state -notin 'idle', 'bad') { Stop-Work } } elseif ($k -in 'settings', 'guide') { Say $k } else { Switch-Talk $k }
}
foreach ($k in 'halt', 'panel', 'mark', 'talk', 'type', 'guide', 'settings', 'close') { $m = New-Object Windows.Controls.MenuItem; $m.Tag = $k; $m.Header = $script:t.$k; $m.Add_Click({ Use-Menu $this.Tag }); [void]$menu.Items.Add($m) }
$menu.Add_Opened({ $menu.Items[0].Visibility = if ($script:state -in 'idle', 'bad') { 'Collapsed' } else { 'Visible' } })
$script:tray = $null; $script:hidden = $false
if (-not $Shot) { try {
  $b = New-Object Drawing.Bitmap 32, 32; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'; $g.FillEllipse([Drawing.Brushes]::White, 1, 1, 30, 30); $q = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(246, 154, 28)), 4; $g.DrawEllipse($q, 3, 3, 26, 26)
  $d = [Drawing.Color]::FromArgb(42, 42, 42); $g.FillEllipse((New-Object Drawing.SolidBrush $d), 10, 9, 5, 5); $q = New-Object Drawing.Pen $d, 3; $q.StartCap = 'Round'; $q.EndCap = 'Round'; $g.DrawArc($q, 9, 9, 14, 13, 20, 140); $g.Dispose()
  $icon = $b.GetHicon(); $n = New-Object Windows.Forms.NotifyIcon; $n.Icon = [Drawing.Icon]::FromHandle($icon); $n.Text = 'Zako CapCut'; $n.ContextMenuStrip = New-Object Windows.Forms.ContextMenuStrip
  foreach ($k in 'show', 'panel', 'settings', 'quit') { $m = New-Object Windows.Forms.ToolStripMenuItem $script:t.$k; $m.Tag = $k; $m.Add_Click({ Use-Menu $this.Tag }); [void]$n.ContextMenuStrip.Items.Add($m) }
  $n.ContextMenuStrip.Add_Opening({ $script:tray.ContextMenuStrip.Items[0].Visible = $script:hidden }); $n.Add_MouseClick({ if ($_.Button -eq 'Left') { Switch-Panel } }); $n.Visible = $true; $script:tray = $n
} catch { $script:tray = $null } }
if (-not $script:tray) { $menu.Items[$menu.Items.Count - 1].Add_Click({ $w.Close() }) }   # nothing to find it by again: then it ends, as before
$script:capcut = $null
function See-CapCut { $on1 = [Diagnostics.Process]::GetProcessesByName('CapCut').Length -gt 0; if ($on1 -and $script:capcut -eq $false -and $script:hidden) { $script:hidden = $false; $w.Show() }; $script:capcut = $on1 }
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
  if ($menu.IsOpen -and ([B]::GetAsyncKeyState(1) -band 0x8000)) { try { $p = New-Object B+Pt; [void][B]::GetCursorPos([ref]$p); $a = $menu.PointToScreen((New-Object Windows.Point 0, 0)); $z = $menu.PointToScreen((New-Object Windows.Point $menu.ActualWidth, $menu.ActualHeight)); if ($p.X -lt $a.X -or $p.Y -lt $a.Y -or $p.X -gt $z.X -or $p.Y -gt $z.Y) { $menu.IsOpen = $false } } catch { } }
  if ([IO.File]::Exists("$on.do")) { $s = ''; try { if (([DateTime]::UtcNow - [IO.File]::GetLastWriteTimeUtc("$on.do")).TotalSeconds -lt 60) { $s = [IO.File]::ReadAllText("$on.do").Trim() }; [IO.File]::Delete("$on.do") } catch { }; if ($s -match '^(mark|talk|type|send( [\w,-]+)?)$') { Switch-Talk $s } elseif ($s -eq 'stop') { Stop-Work } elseif ($s -eq 'here') { $script:hidden = $false; $w.Show(); if ($script:state -in 'idle', 'bad') { Set-Pulse $true; $script:show = $clock.ElapsedMilliseconds + 9000 }; Show-Words $orb.ToolTip 9000 } }
  if ($script:show -and $clock.ElapsedMilliseconds -gt $script:show) { $script:show = 0; if ($script:state -in 'idle', 'bad') { Set-Pulse $false } }
  if ((++$script:slow) % 7) { return }
  if ([IO.File]::Exists("$on.show")) { try { [IO.File]::Delete("$on.show") } catch { }; $script:hidden = $false; $w.Show() }
  if (-not ($script:slow % 21)) { See-CapCut }
  Read-Language
  if (-not $Shot -and -not [IO.File]::Exists($on)) { $w.Close(); return }
  if ([B]::Ended) { # what runs the button is gone
    if ($script:state -ne 'idle') { $script:state = 'idle'; Set-Pulse $false; Show-Words $script:t.dead 9000 } elseif (-not $bubble.IsOpen) { $w.Close(); return }
  }
  if ($script:hidden) { return }
  [void][B]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), 0, 0, 0, 0, 0x13)
  if ($Shot -and [IO.File]::Exists($Shot)) { [IO.File]::Delete($Shot); $a = New-Object Windows.Input.MouseButtonEventArgs ([Windows.Input.Mouse]::PrimaryDevice), 0, 'Left'; $a.RoutedEvent = [Windows.UIElement]::MouseLeftButtonDownEvent; $orb.RaiseEvent($a); $a = New-Object Windows.Input.MouseButtonEventArgs ([Windows.Input.Mouse]::PrimaryDevice), 0, 'Left'; $a.RoutedEvent = [Windows.UIElement]::MouseLeftButtonUpEvent; $orb.RaiseEvent($a) }
}); $c.Start()
$w.Add_Closed({ [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() }); See-CapCut
if ($Quiet -and $script:tray -and -not $script:capcut) { $script:hidden = $true } else { $w.Show(); $n = Count-Notes; if ($n -and -not $Shot) { Show-Words ($script:t.left -f $n) 9000 } }
try { [Windows.Threading.Dispatcher]::Run() } finally { if ($script:tray) { $script:tray.Visible = $false; $script:tray.Dispose(); [void][B]::DestroyIcon($icon) }; if (-not $Shot) { try { if ([IO.File]::ReadAllText($on).StartsWith("$PID ")) { [IO.File]::Delete($on) } } catch { }; $lock.ReleaseMutex() } }
