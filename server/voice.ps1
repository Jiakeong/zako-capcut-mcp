# The glowing glass sign that pops out under the camera while Zako listens, thinks, speaks or works. It can be dragged; the X closes it, and with it the microphone.
# What it shows comes from the file $Sign: {"s": state, "t": text, "b": [[action, label], ...]}. A pressed button goes to $Sign.act, a close to $Sign.stop.
param([string]$Sign, [string]$Shot = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type 'using System; using System.Runtime.InteropServices; public static class Z { [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v); [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f); }'
$cs = [IO.File]::ReadAllText("$PSScriptRoot\glass.cs"); $glassy = $true
try { Add-Type -TypeDefinition $cs -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml } catch { $glassy = $false }
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako voice" Width="1100" Height="240" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Grid x:Name="Root">
  <Rectangle x:Name="Pane" Fill="White"/>
  <Border x:Name="Plain" Visibility="Collapsed" Background="#FAFFFFFF" BorderBrush="#F6A630" BorderThickness="2" CornerRadius="34" HorizontalAlignment="Center" VerticalAlignment="Center"/>
  <Grid x:Name="Body" Height="68" HorizontalAlignment="Center" VerticalAlignment="Center" Background="#01FFFFFF" Cursor="SizeAll" Opacity="0">
   <Canvas Width="34" Height="30" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="15,0,0,0" IsHitTestVisible="False"><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" x:Name="Eye" Fill="#2A2A2A"/><Path x:Name="Smile" Data="M6,16 C10,25 23,25 27,15" Stroke="#2A2A2A" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas>
   <StackPanel Orientation="Horizontal" Margin="88,0,16,0">
    <TextBlock x:Name="Words" Foreground="#2A2A2A" FontSize="17" FontWeight="SemiBold" MaxWidth="430" Margin="0,0,10,1" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"><TextBlock.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="6" Opacity=".6" Color="White"/></TextBlock.Effect></TextBlock>
    <StackPanel x:Name="Buttons" Orientation="Horizontal" VerticalAlignment="Center"/>
    <Border x:Name="Close" Width="30" Height="30" Margin="8,0,0,0" CornerRadius="15" Background="#59FFFFFF" Cursor="Hand" VerticalAlignment="Center"><Path x:Name="Cross" Data="M0,0 L9,9 M9,0 L0,9" Stroke="#2A2A2A" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   </StackPanel>
  </Grid>
 </Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pane', 'Plain', 'Body', 'Words', 'Buttons', 'Close', 'Eye', 'Smile', 'Cross') { $e[$n] = $w.FindName($n) }
$brush = { param($c) New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($c)) }
# Without a graphics card that can do it, a plain white sign takes the place of the glass.
if (-not [Windows.Media.RenderCapability]::IsPixelShaderVersionSupported(3, 0)) { $glassy = $false }
$glass = $null; if ($glassy) { try { $glass = New-Object Glass $w, $e.Pane; $glass.Content = $e.Body; $glass.Y = 120; $glass.LensR = 44 } catch { $glass = $null } }
if (-not $glass) { $e.Pane.Visibility = 'Collapsed'; $e.Plain.Visibility = 'Visible'; $e.Body.Opacity = 1 }
$w.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; [void][Z]::SetWindowLong($h, -20, ([Z]::GetWindowLong($h, -20) -bor 0x08000080)); if ($glass) { $glass.Start($Shot, $false) } })
$e.Body.Add_SizeChanged({ if ($glass) { $glass.ToW = $e.Body.ActualWidth / 2; $glass.ToH = $e.Body.ActualHeight / 2 } else { $e.Plain.Width = $e.Body.ActualWidth; $e.Plain.Height = $e.Body.ActualHeight } })
# Under the camera at first; after the user has dragged it, it stays where they put it.
$script:quit = $false; $script:leaving = $false; $script:done = $false; $script:up = $false; $script:said = -1000; $script:raw = ''; $script:state = ''
$clock = [Diagnostics.Stopwatch]::StartNew()
$area = [Windows.SystemParameters]::WorkArea
# On the screen of the floating button, if that is showing on another one.
try { if ([IO.File]::Exists((Join-Path $env:TEMP 'zako-capcut-button.on'))) { Add-Type -AssemblyName System.Drawing, System.Windows.Forms; $p = [IO.File]::ReadAllText((Join-Path $env:USERPROFILE '.zako-capcut\button.txt')).Split(' '); $k = [Windows.Forms.Screen]::PrimaryScreen.Bounds.Width / [Windows.SystemParameters]::PrimaryScreenWidth; $a = [Windows.Forms.Screen]::FromPoint((New-Object Drawing.Point ([int](([double]$p[0] + 52) * $k)), ([int](([double]$p[1] + 52) * $k)))).WorkingArea; $area = New-Object Windows.Rect ($a.X / $k), ($a.Y / $k), ($a.Width / $k), ($a.Height / $k) } } catch { }
$w.Left = $area.X + ($area.Width - $w.Width) / 2; $w.Top = $area.Y - 52   # the window is larger than the sign, so that its light can fade out; the sign itself sits 34 below the edge
$leave = { if (-not $script:leaving) { $script:leaving = $true; if ($glass) { $glass.Leaving = $true }; $script:out = $clock.ElapsedMilliseconds + $(if ($glass) { 420 } else { 0 }) } }
# Closed in any way other than by Zako itself (the X, Alt+F4): that means stop. The microphone also closes when the .on file is no longer renewed.
$stop = { if (-not $script:done) { $script:done = $true; $script:quit = $true; try { [IO.File]::WriteAllText("$Sign.stop", '') } catch { } } }
$w.Add_Closed({ & $stop })
$e.Close.Add_MouseLeftButtonDown({ $_.Handled = $true })
$e.Close.Add_MouseLeftButtonUp({ $_.Handled = $true; & $stop; & $leave })
$e.Body.Add_MouseLeftButtonDown({ try { $w.DragMove() } catch { } })
$w.Add_ContentRendered({ $script:up = $true })
# The words are charcoal over something light and white over something dark, as the glass lets it through.
$script:dark = $false
function Set-ButtonInk($b) {
  $c = if ($b.Uid -eq 'main') { if ($script:dark) { '#F2FFFFFF', '#2A2A2A' } else { '#2A2A2A', '#FFFFFF' } } elseif ($script:dark) { '#38FFFFFF', '#FFFFFF' } else { '#73FFFFFF', '#2A2A2A' }
  $b.Background = & $brush $c[0]; $b.Child.Foreground = & $brush $c[1]
}
function Set-Ink {
  $ink = & $brush $(if ($script:dark) { '#FFFFFF' } else { '#2A2A2A' }); $e.Words.Foreground = $ink; $e.Eye.Fill = $ink; $e.Smile.Stroke = $ink; $e.Cross.Stroke = $ink
  $e.Words.Effect.Color = if ($script:dark) { [Windows.Media.Color]::FromRgb(30, 16, 6) } else { [Windows.Media.Colors]::White }
  $e.Close.Background = & $brush $(if ($script:dark) { '#33FFFFFF' } else { '#59FFFFFF' }); foreach ($b in $e.Buttons.Children) { Set-ButtonInk $b }
}
function Add-Button($act, $label, $main) {
  $b = New-Object Windows.Controls.Border; $b.CornerRadius = 17; $b.Padding = '15,7,15,8'; $b.Margin = '3,0,3,0'; $b.Cursor = 'Hand'; $b.Tag = $act
  $t = New-Object Windows.Controls.TextBlock; $t.Text = $label; $t.FontSize = 15; $t.FontWeight = 'SemiBold'; $b.Child = $t; $b.Uid = if ($main) { 'main' } else { 'side' }; Set-ButtonInk $b
  $b.Add_MouseEnter({ $this.Opacity = 0.8 }); $b.Add_MouseLeave({ $this.Opacity = 1 }); $b.Add_MouseLeftButtonDown({ $_.Handled = $true })
  $b.Add_MouseLeftButtonUp({ $_.Handled = $true; try { [IO.File]::WriteAllText("$Sign.act", $this.Tag) } catch { } })
  [void]$e.Buttons.Children.Add($b)
}
function Read-Shared($f) { $s = New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite, Delete'; try { (New-Object IO.StreamReader $s, ([Text.Encoding]::UTF8)).ReadToEnd() } finally { $s.Dispose() } }
$level = 0.0
$tick = {
  $now = $clock.ElapsedMilliseconds
  if ($script:leaving) {
    if (-not $script:quit -and [IO.File]::Exists($Sign)) { $script:leaving = $false; $script:done = $false; $script:raw = ''; if ($glass) { $glass.Leaving = $false } }   # wanted again after all
    else { if ($now -ge $script:out) { $w.Close() }; return }
  }
  try { $age = ((Get-Date) - [IO.File]::GetLastWriteTime($Sign)).TotalSeconds; $raw = Read-Shared $Sign } catch { if (-not [IO.File]::Exists($Sign)) { $script:done = $true; & $leave }; return }
  if ($raw -and $raw -ne $script:raw) {
    try { $o = $raw | ConvertFrom-Json } catch { return }   # caught half-written: the next look gets it
    $script:raw = $raw; $e.Words.Text = [string]$o.t
    $script:state = $o.s; $e.Buttons.Children.Clear(); $i = 0; foreach ($b in $o.b) { $i++; Add-Button $b[0] $b[1] ($i -eq @($o.b).Count) }
  }
  # Zako itself may be busy for minutes while it works; in any other state six silent seconds mean it is gone.
  if ($age -gt $(if ($script:state -eq 'working') { 240 } else { 6 }) ) { $script:done = $true; $script:quit = $true; & $leave; return }
  if ($script:up -and $now - $script:said -gt 400) { $script:said = $now; [void][Z]::SetWindowPos((New-Object Windows.Interop.WindowInteropHelper $w).Handle, [IntPtr](-1), 0, 0, 0, 0, 0x13); try { [IO.File]::WriteAllText("$Sign.on", '') } catch { } }
  if ($glass -and $glass.Dark -ne $script:dark) { $script:dark = $glass.Dark; Set-Ink }
  $level = 0.0
  if ($script:state -eq 'listening') { try { $level = [double]::Parse((Read-Shared "$Sign.lvl"), [Globalization.CultureInfo]::InvariantCulture) } catch { } }
  elseif ($script:state -eq 'speaking') { $level = 0.3 + 0.3 * [Math]::Sin($now / 90.0) * [Math]::Sin($now / 370.0) } elseif ($script:state -in 'working', 'thinking') { $level = 0.25 + 0.25 * [Math]::Sin($now / 260.0) }
  if ($glass) { $glass.Loud = $level; $glass.Light = if ($script:state -in 'listening', 'speaking') { 0.9 } elseif ($script:state -in 'working', 'thinking') { 0.7 } else { 0.35 } }
  if ($Shot -and $now -gt 6000) { $script:done = $true; & $leave }   # for the tests: may be photographed for six seconds
}
& $tick
$t = New-Object Windows.Threading.DispatcherTimer ([Windows.Threading.DispatcherPriority]::Render); $t.Interval = [TimeSpan]::FromMilliseconds(33); $t.Add_Tick($tick); $t.Start()
try { [void]$w.ShowDialog() } catch [InvalidOperationException] { } finally { if ($glass) { $glass.Stop() }; Remove-Item -LiteralPath $(if ($script:quit -or $Shot) { "$Sign.on", "$Sign.act", $Sign } else { "$Sign.on", "$Sign.act" }) -Force -ErrorAction SilentlyContinue }   # already over before it could show
