# Zako's panel: a sheet of liquid glass. It only draws: every word, page and rule comes from the program that starts it, in the file $Guide, as a head and three stacks of blocks (top, body, foot). Only a stack that changed is drawn again.
# It answers with "do <what>" for a press and "set <field> =<text>" for what is typed. "$Guide.show" brings it to the front as it was, "$Guide.hide" puts it out of sight, "$Guide.quit" ends it.
param([string]$Skin = 'amber', [string]$Guide = '', [switch]$Hidden, [string]$Version = '', [int]$Owner = 0)
$ErrorActionPreference = 'Stop'
Add-Type 'using System; using System.Runtime.InteropServices; public static class P { [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on); [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
  public static void Front(IntPtr h) { uint a = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), b = GetCurrentThreadId(); if (a != b) AttachThreadInput(b, a, true); SetForegroundWindow(h); if (a != b) AttachThreadInput(b, a, false); } }'
# Its own name in Windows, so the taskbar gives Zako its own button with Zako's icon, instead of grouping it under PowerShell.
try { [void][P]::SetCurrentProcessExplicitAppUserModelID('Zako.CapCut') } catch { }
$lock = New-Object Threading.Mutex $false, 'ZakoCapcutSettings'; $mine = $false; try { $mine = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
if (-not $mine) { # one panel is enough. The same version comes to the front; an older one is asked to go
  $there = ''; try { $there = [IO.File]::ReadAllText("$Guide.on") } catch { }
  if (-not $Version -or $there.EndsWith(" $Version")) { if (-not $Hidden) { $h = [P]::FindWindow($null, 'Zako'); [IO.File]::WriteAllText("$Guide.show", ''); if ($h -ne [IntPtr]::Zero) { [P]::Front($h) } }; exit 0 }
  [IO.File]::WriteAllText("$Guide.quit", ''); try { $mine = $lock.WaitOne(8000) } catch [Threading.AbandonedMutexException] { $mine = $true }; if (-not $mine) { exit 1 }
}
if ($Guide) { foreach ($f in 'show', 'hide', 'quit') { try { [IO.File]::Delete("$Guide.$f") } catch { } }; try { [IO.File]::WriteAllText("$Guide.on", "$PID $Version") } catch { } }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
. "$PSScriptRoot\skin.ps1"
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako" Width="600" SizeToContent="Height" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Window.Resources>
  <Style x:Key="Focus" TargetType="Control"><Setter Property="Template"><Setter.Value><ControlTemplate><Rectangle RadiusX="17" RadiusY="17" Margin="-3" StrokeThickness="2" Stroke="{DynamicResource ink}"/></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="CheckBox"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
   <Grid Width="52" Height="30" Background="Transparent"><Border x:Name="Off" CornerRadius="15" Background="#99A6A6A6"/><Border x:Name="On" CornerRadius="15" Opacity="0" Background="{DynamicResource fill}"/><Border x:Name="Ring" CornerRadius="15" BorderThickness="0" BorderBrush="{DynamicResource ink}"/>
    <Ellipse Width="24" Height="24" Fill="White" HorizontalAlignment="Left" Margin="3,0,0,0"><Ellipse.RenderTransform><TranslateTransform x:Name="Slide"/></Ellipse.RenderTransform></Ellipse></Grid>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Slide" Storyboard.TargetProperty="X" To="22" Duration="0:0:0.16"/><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Slide" Storyboard.TargetProperty="X" To="0" Duration="0:0:0.16"/><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ScrollBar"><Setter Property="Width" Value="6"/><Setter Property="MinWidth" Value="6"/><Setter Property="Margin" Value="8,0,-14,0"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border CornerRadius="3" Background="{DynamicResource line}"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Half" TargetType="RadioButton"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton"><Border x:Name="b" CornerRadius="14" Height="28" Padding="14,0" Background="Transparent" BorderThickness="0" BorderBrush="{DynamicResource ink}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource fill}"/><Setter Property="Foreground" Value="{DynamicResource onfill}"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="1.5"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Drop" TargetType="RadioButton"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton"><Grid Width="42" Height="42" Background="Transparent"><Ellipse x:Name="Sel" Stroke="{DynamicResource ring}" StrokeThickness="2.5" Opacity="0"/><Ellipse Margin="5" Fill="{DynamicResource ball}"/><Ellipse Margin="8,18,8,6" Fill="{DynamicResource pool}"/><Ellipse Margin="5" Stroke="{DynamicResource ring}" StrokeThickness="3"/><Ellipse Margin="11,8,11,20" Fill="{DynamicResource gleam}"/></Grid>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="Sel" Property="Opacity" Value="1"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Push" TargetType="Button"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="BorderBrush" Value="{DynamicResource line}"/><Setter Property="Background" Value="{DynamicResource soft}"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="18" MinHeight="36" Padding="16,0" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1.5"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource ink}"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value=".6"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value=".38"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Many" TargetType="ToggleButton"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToggleButton"><Border x:Name="b" CornerRadius="14" Height="28" Padding="14,0" Margin="1" Background="Transparent" BorderThickness="1.5" BorderBrush="Transparent"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource fill}"/><Setter Property="Foreground" Value="{DynamicResource onfill}"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource ink}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Round" TargetType="Button"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="7,0,0,0"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" Width="32" Height="32" CornerRadius="16" Background="{DynamicResource soft}" BorderBrush="{DynamicResource ink}" BorderThickness="0"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="1.5"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Wide" TargetType="Button"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,6"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="14" Padding="14,9" Background="{DynamicResource soft}" BorderBrush="{DynamicResource line}" BorderThickness="1.5"><ContentPresenter HorizontalAlignment="Stretch"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource ink}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Tick" TargetType="ToggleButton"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToggleButton"><Border Background="Transparent" Padding="0,3"><StackPanel Orientation="Horizontal"><Border x:Name="b" Width="22" Height="22" CornerRadius="7" BorderThickness="1.8" BorderBrush="{DynamicResource ink}" Background="{DynamicResource soft}"><Path x:Name="p" Data="M0,4 L4,8 L11,0" Stroke="{DynamicResource onfill}" StrokeThickness="2.2" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Hidden"/></Border></StackPanel></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource fill}"/><Setter TargetName="p" Property="Visibility" Value="Visible"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Tile" TargetType="Button"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Width" Value="178"/><Setter Property="Margin" Value="0,0,8,10"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="14" Padding="4" BorderThickness="2" BorderBrush="Transparent" Background="Transparent"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource ink}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Link" TargetType="Button"><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="{DynamicResource quiet}"/><Setter Property="FontSize" Value="14.5"/><Setter Property="Margin" Value="0,0,18,0"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" Background="Transparent" Padding="0,8" BorderBrush="{DynamicResource ink}" BorderThickness="0"><TextBlock x:Name="t" Text="{TemplateBinding Content}" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="TextDecorations" Value="Underline"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value=".38"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid Margin="44">
  <Rectangle x:Name="Pane" Margin="-44" Fill="White"/>
  <Border x:Name="Shade" CornerRadius="30" Background="{DynamicResource card}"><Border.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="42" Opacity=".55" Color="#F6B94A"/></Border.Effect></Border>
  <Border x:Name="Card" CornerRadius="30" Background="{DynamicResource card}" BorderThickness="1.5" BorderBrush="{DynamicResource edge}">
   <StackPanel x:Name="All" Margin="28,20,28,22">
    <Grid x:Name="Bar" Background="Transparent" Cursor="SizeAll" Margin="0,0,0,12"><DockPanel LastChildFill="True" Margin="0,0,170,0"><Canvas Width="34" Height="30" Margin="0,0,10,0"><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" Fill="{DynamicResource ink}"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="{DynamicResource ink}" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas><Button x:Name="Swap" DockPanel.Dock="Right" Style="{StaticResource Link}" Margin="12,0,0,0" VerticalAlignment="Center"/><TextBlock x:Name="Head" Foreground="{DynamicResource ink}" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/></DockPanel>
     <StackPanel x:Name="Icons" Orientation="Horizontal" HorizontalAlignment="Right"/></Grid>
    <Border x:Name="Tabs" HorizontalAlignment="Left" Margin="0,0,0,12"/>
    <StackPanel x:Name="Top"/>
    <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False"><StackPanel x:Name="Body"/></ScrollViewer>
    <StackPanel x:Name="Foot"/>
   </StackPanel></Border></Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x)); $e = @{}; foreach ($n in 'Bar', 'Head', 'Swap', 'Icons', 'Tabs', 'Top', 'Scroll', 'Body', 'Foot', 'Pane', 'Shade', 'Card', 'All') { $e[$n] = $w.FindName($n) }
# Zako's own mark for the taskbar and the Alt-Tab list: a white disc, an orange ring and the one-eyed smile, the same as the floating button and the tray.
try {
  $ib = New-Object Drawing.Bitmap 64, 64; $ig = [Drawing.Graphics]::FromImage($ib); $ig.SmoothingMode = 'AntiAlias'
  $ig.FillEllipse([Drawing.Brushes]::White, 2, 2, 60, 60); $iq = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(246, 154, 28)), 8; $ig.DrawEllipse($iq, 6, 6, 52, 52)
  $id = [Drawing.Color]::FromArgb(42, 42, 42); $ig.FillEllipse((New-Object Drawing.SolidBrush $id), 20, 18, 10, 10); $iq = New-Object Drawing.Pen $id, 6; $iq.StartCap = 'Round'; $iq.EndCap = 'Round'; $ig.DrawArc($iq, 18, 18, 28, 26, 20, 140); $ig.Dispose()
  $w.Icon = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($ib.GetHicon(), [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
} catch { }
# The same glass as the sign, with more of the look's own colour in it, because a card of small words must stay easy to read.
$glass = $null
try { if ([Windows.Media.RenderCapability]::IsPixelShaderVersionSupported(3, 0)) { Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\glass.cs")) -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml; $glass = New-Object Glass $w, $e.Pane; $glass.Round = 30; $glass.Light = 0.3; $glass.ToW = 236; $glass.Content = $e.Card } } catch { $glass = $null }
if ($glass) { $e.Shade.Visibility = 'Collapsed'; $e.Card.Background = [Windows.Media.Brushes]::Transparent; $e.Card.BorderBrush = [Windows.Media.Brushes]::Transparent; $e.Card.Add_SizeChanged({ $glass.ToW = $e.Card.ActualWidth / 2; $glass.ToH = $e.Card.ActualHeight / 2; $glass.Y = $e.Card.ActualHeight / 2 + 44 }) } else { $e.Pane.Visibility = 'Collapsed' }$script:over = $null
function Set-Look([string]$n) { $script:Skin = $n; $script:over = $null; Use-Skin $w $n; if ($glass) { Set-Card $glass $n; Set-Over } else { $e.Shade.Effect.Color = Color-Of (Get-Skin $n).top } }
function Set-Over { if ($glass -and $glass.Dark -ne $script:over) { $script:over = $glass.Dark; Use-Ink $w $script:Skin $glass.Dark } }
Set-Look $(if ($skins.ContainsKey($Skin)) { $Skin } else { 'amber' })
$script:fields = @{}; $script:dirty = @{}; $script:waiting = $null; $script:view = $null; $clock = [Diagnostics.Stopwatch]::StartNew()
function Say([string]$s) { try { [Console]::Out.WriteLine($s); [Console]::Out.Flush() } catch { } }
function Coded([string]$s) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)) }
function Send-Field([string]$id) { if ($script:dirty.ContainsKey($id)) { $script:dirty.Remove($id); if ($script:fields[$id]) { Say "set $id =$(Coded $script:fields[$id].Text)" } } }
function Send-Fields { foreach ($k in @($script:dirty.Keys)) { Send-Field $k } }
# A press counts once: until it has been dealt with, the panel takes no other. A few things are done here: "!" opens something on this computer, ">" also puts the panel out of the way.
function Do-Act([string]$a, [string]$data = '') {
  if ($script:waiting -ne $null -and $a -notlike 'guide stop*') { return }; Send-Fields; $away = $false
  if ($a.StartsWith('!open ')) { try { [void][Diagnostics.Process]::Start($a.Substring(6)); $w.Topmost = $false } catch { }; return }
  if ($a.StartsWith('!play ')) { Play-Sound $a.Substring(6); return }
  if ($a.StartsWith('!folder ')) { $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = $script:view.pick; $d.ShowNewFolderButton = $false; $w.Topmost = $false; try { if ($d.ShowDialog() -ne 'OK') { return }; $data = $d.SelectedPath } finally { $w.Topmost = $true; $d.Dispose() }; $a = $a.Substring(8) }
  if ($a.StartsWith('!file ')) { $p = $a.Substring(6).Split([char[]]'|', 2); $d = New-Object Windows.Forms.OpenFileDialog; $d.Filter = $p[1]; $w.Topmost = $false; try { if ($d.ShowDialog() -ne 'OK') { return }; $data = $d.FileName } finally { $w.Topmost = $true; $d.Dispose() }; $a = $p[0] }
  if ($a.StartsWith('!save ')) { $p = $a.Substring(6).Split([char[]]'|', 3); $d = New-Object Windows.Forms.SaveFileDialog; $d.FileName = $p[1]; $d.Filter = $p[2]; $w.Topmost = $false; try { if ($d.ShowDialog() -ne 'OK') { return }; $data = $d.FileName } finally { $w.Topmost = $true; $d.Dispose() }; $a = $p[0] }
  if ($a.StartsWith('>')) { $a = $a.Substring(1); $away = $true }
  $script:waiting = $clock.ElapsedMilliseconds; Say "do $a$(if ($data) { " =$(Coded $data)" })"; if ($away) { Put-Away }
}
$script:player = $null
function Play-Sound([string]$s) { $p = $s.Split([char[]]' ', 2); if (-not $script:player) { $script:player = New-Object Windows.Media.MediaPlayer }; try { $script:player.Stop(); $script:player.Open((New-Object Uri $p[1])); $script:player.Volume = [double]::Parse($p[0], [Globalization.CultureInfo]::InvariantCulture); $script:player.Play() } catch { } }
$press = { Do-Act ([string]$this.Tag) }
function See($what, $yes) { $what.Visibility = if ($yes) { 'Visible' } else { 'Collapsed' } }
function Ref($what, $prop, [string]$name) { $what.SetResourceReference($prop, $name) }
function Named($what, [string]$s) { [Windows.Automation.AutomationProperties]::SetName($what, $s) }
function Text($s, $size, $brush, $bold) { $b = New-Object Windows.Controls.TextBlock; $b.Text = $s; $b.FontSize = $size; Ref $b ([Windows.Controls.TextBlock]::ForegroundProperty) $brush; $b.TextWrapping = 'Wrap'; if ($bold) { $b.FontWeight = 'SemiBold' }; $b }
function One-Line($t) { $t.TextWrapping = 'NoWrap'; $t.TextTrimming = 'CharacterEllipsis'; $t }
function Set-Main($b, $yes) { Ref $b ([Windows.Controls.Control]::BackgroundProperty) $(if ($yes) { 'fill' } else { 'soft' }); Ref $b ([Windows.Controls.Control]::ForegroundProperty) $(if ($yes) { 'onfill' } else { 'ink' }) }
function New-Button($a) {
  $b = New-Object Windows.Controls.Button; $n = [int]$a[2]; $b.Style = $w.FindResource($(if ($n -eq 3) { 'Link' } else { 'Push' })); $b.Tag = [string]$a[0]; $b.Content = $(if ($n -eq 2) { [char]0x25CF + ' ' + $a[1] } else { [string]$a[1] }); Named $b ([string]$a[1])
  if ($n -eq 2) { Ref $b ([Windows.Controls.Control]::BorderBrushProperty) 'ink' } elseif ($n -ne 3) { Set-Main $b ($n -eq 1) }; $b.IsEnabled = $n -ne 4; $b.Add_Click($press); $b
}
function New-Link($l) { New-Button @($l[0], $l[1], 3) }
function New-Pill($wrap) { $b = New-Object Windows.Controls.Border; $b.CornerRadius = 17; Ref $b ([Windows.Controls.Border]::BackgroundProperty) 'soft'; $b.Padding = '3'; $b.HorizontalAlignment = 'Left'; $b.VerticalAlignment = 'Center'; if ($wrap) { $b.Child = New-Object Windows.Controls.WrapPanel } else { $b.Child = New-Object Windows.Controls.StackPanel; $b.Child.Orientation = 'Horizontal' }; $b }
$script:groups = 0
function Fill-Pill($pill, $list, [string]$act, $many) {
  $script:groups++; foreach ($o in $list) {
    if ($many) { $r = New-Object Windows.Controls.Primitives.ToggleButton; $r.Style = $w.FindResource('Many') } else { $r = New-Object Windows.Controls.RadioButton; $r.GroupName = "g$($script:groups)"; $r.Style = $w.FindResource('Half') }
    $r.Tag = "$act $($o[0])"; $r.Content = [string]$o[1]; $r.IsChecked = [bool]$o[2]; Named $r ([string]$o[1]); $r.Add_Click($press); [void]$pill.Child.Children.Add($r)
  }
}
$script:pictures = @{}
function Picture-Of([string]$f, [int]$wide) {
  $k = "$f $wide"; if (-not $script:pictures[$k]) { $i = New-Object Windows.Media.Imaging.BitmapImage; $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.CreateOptions = 'IgnoreImageCache'; $i.DecodePixelWidth = $wide; $i.UriSource = New-Object Uri $f; $i.EndInit(); $i.Freeze(); if ($script:pictures.Count -gt 300) { $script:pictures = @{} }; $script:pictures[$k] = $i }
  $b = New-Object Windows.Media.ImageBrush $script:pictures[$k]; $b.Stretch = 'UniformToFill'; $b
}
function New-Frame($pic, $alt, $wide, $high, $size) { # a picture, or its name where there is none
  $z = New-Object Windows.Controls.Border; $z.Height = $high; if ($wide) { $z.Width = $wide }; $z.CornerRadius = 10; $z.BorderThickness = 1.5; Ref $z ([Windows.Controls.Border]::BorderBrushProperty) 'line'; Ref $z ([Windows.Controls.Border]::BackgroundProperty) 'soft'; $done = $false
  if ($pic) { try { $z.Background = Picture-Of $pic $(if ($wide) { 2 * $wide } else { 280 }); $done = $true } catch { } }
  if (-not $done -and $alt) { $c = Text $alt $size 'quiet' $false; $c.HorizontalAlignment = 'Center'; $c.VerticalAlignment = 'Center'; $c.TextAlignment = 'Center'; $c.Margin = '6'; $c.MaxHeight = $high - 14; $c.TextTrimming = 'CharacterEllipsis'; $z.Child = $c }
  $z
}
function New-Mark([string]$k) { # done, not possible, now, or still to do
  $m = New-Object Windows.Controls.Border; $m.Width = 18; $m.Height = 18; $m.CornerRadius = 9; $m.Margin = '0,1,10,0'; $m.VerticalAlignment = 'Top'; $q = $null
  if ($k -eq 'yes') { Ref $m ([Windows.Controls.Border]::BackgroundProperty) 'fill'; $q = 'M0,4 L3,7 L9,0'; $c = 'onfill' } elseif ($k -eq 'miss') { Ref $m ([Windows.Controls.Border]::BackgroundProperty) 'line'; $q = 'M0,0 L7,7 M7,0 L0,7'; $c = 'ink' } else { $m.BorderThickness = 2; Ref $m ([Windows.Controls.Border]::BorderBrushProperty) $(if ($k -in 'now', 'must') { 'ring' } else { 'line' }) }
  if ($q) { $p = New-Object Windows.Shapes.Path; $p.Data = [Windows.Media.Geometry]::Parse($q); $p.StrokeThickness = 1.8; Ref $p ([Windows.Shapes.Shape]::StrokeProperty) $c; $p.HorizontalAlignment = 'Center'; $p.VerticalAlignment = 'Center'; $m.Child = $p }; $m
}
function New-Field($b) {
  $f = New-Object Windows.Controls.Border; $f.CornerRadius = 16; Ref $f ([Windows.Controls.Border]::BackgroundProperty) 'soft'; Ref $f ([Windows.Controls.Border]::BorderBrushProperty) 'line'; $f.BorderThickness = 1.5; $g = New-Object Windows.Controls.Grid; if ($b.w) { $f.Width = $b.w }
  $h = Text $b.hint 15 'quiet' $false; $h.Margin = '15,8,12,8'; $h.IsHitTestVisible = $false; $h.VerticalAlignment = 'Top'; $h.MaxHeight = 21 * [Math]::Max(1, [int]$b.lines); $h.TextTrimming = 'CharacterEllipsis'; $t = New-Object Windows.Controls.TextBox; $t.Tag = $b; $t.FontSize = 15; $t.MaxLength = 1000; $t.TextWrapping = 'Wrap'; $t.MaxHeight = 130; $t.MinHeight = [Math]::Max(36, 21 * [int]$b.lines + 14); $t.VerticalScrollBarVisibility = 'Auto'
  $t.Background = [Windows.Media.Brushes]::Transparent; $t.BorderThickness = 0; $t.Padding = '10,7,8,7'; Ref $t ([Windows.Controls.Control]::ForegroundProperty) 'ink'; Ref $t ([Windows.Controls.TextBox]::CaretBrushProperty) 'ink'; Named $t ([string]$b.hint)
  $id = [string]$b.id; $was = $script:fields[$id]; $t.Text = $(if ($was -and $script:dirty.ContainsKey($id)) { $was.Text } else { [string]$b.t }); $h.Visibility = if ($t.Text) { 'Hidden' } else { 'Visible' }; $script:fields[$id] = $t; $t.Resources['hint'] = $h
  $t.Add_TextChanged({ $this.Resources['hint'].Visibility = if ($this.Text) { 'Hidden' } else { 'Visible' }; $script:dirty[[string]$this.Tag.id] = $clock.ElapsedMilliseconds })
  $t.Add_LostKeyboardFocus({ if ($script:fields[[string]$this.Tag.id] -eq $this) { Send-Field ([string]$this.Tag.id) } })
  $t.Add_PreviewKeyDown({ if ($_.Key -eq 'Return' -and -not ([Windows.Input.Keyboard]::Modifiers -band 'Shift')) { $_.Handled = $true; if ($this.Tag.send) { if ($this.Text.Trim()) { Do-Act ([string]$this.Tag.send) } } else { Send-Fields; [void]$this.MoveFocus((New-Object Windows.Input.TraversalRequest 'Next')) } } })
  [void]$g.Children.Add($h); [void]$g.Children.Add($t); $f.Child = $g; if (-not $b.b) { return $f }
  $d = New-Object Windows.Controls.DockPanel; $s = New-Button @([string]$b.send, [string]$b.b, 0); $s.Margin = '8,0,0,0'; $s.VerticalAlignment = 'Bottom'; [Windows.Controls.DockPanel]::SetDock($s, 'Right'); [void]$d.Children.Add($s); [void]$d.Children.Add($f); $d
}
function New-Row($q) { # one change: its picture and time, the words, and what can be done with it
  $row = New-Object Windows.Controls.Border; Ref $row ([Windows.Controls.Border]::BorderBrushProperty) 'line'; $row.BorderThickness = '0,1,0,0'; $row.Padding = '0,12,0,8'; $d = New-Object Windows.Controls.DockPanel; $f = New-Object Windows.Controls.StackPanel; $f.Margin = '0,0,14,0'; $f.Width = $(if ($q.small) { 84 } else { 116 }); $f.VerticalAlignment = 'Top'
  [void]$f.Children.Add((New-Frame $q.pic $q.alt $f.Width $(if ($q.small) { 48 } else { 66 }) 12.5))
  if ($q.tick) { $c = New-Object Windows.Controls.Primitives.ToggleButton; $c.Tag = [string]$q.tick[0]; $c.Style = $w.FindResource('Tick'); $c.IsChecked = [bool]$q.tick[1]; $c.Margin = '0,6,0,0'; $c.HorizontalAlignment = 'Left'; Named $c ([string]$q.n); $c.Add_Click($press); [void]$f.Children.Add($c) }
  [void]$d.Children.Add($f); $s = New-Object Windows.Controls.StackPanel; $s1 = New-Object Windows.Controls.DockPanel; $m = New-Object Windows.Controls.Border; $m.CornerRadius = 11; $m.Padding = '10,2,10,3'; $m.VerticalAlignment = 'Center'; $fill = $q.tag[1] -eq 'fill'; $m.Child = Text ((@($q.n, $q.tag[0]) | Where-Object { $_ }) -join '  ') 13.5 $(if ($fill) { 'onfill' } else { 'ink' }) $true; Ref $m ([Windows.Controls.Border]::BackgroundProperty) $(if ($fill) { 'fill' } else { 'soft' }); if ($q.tag[1] -eq 'ring') { $m.BorderThickness = 1.5; Ref $m ([Windows.Controls.Border]::BorderBrushProperty) 'ring' }
  [void]$s1.Children.Add($m); if ($q.meta) { $c = One-Line (Text $q.meta 13.5 'quiet' $false); $c.ToolTip = $q.meta; $c.Margin = '10,0,0,0'; $c.VerticalAlignment = 'Center'; [void]$s1.Children.Add($c) }; [void]$s.Children.Add($s1)
  if ($q.field) { $c = New-Field $q.field; $c.Margin = '0,7,0,0'; [void]$s.Children.Add($c) } elseif ($q.text) { $c = Text $q.text 15.5 'ink' $true; $c.Margin = '0,6,0,0'; [void]$s.Children.Add($c) }
  if ($q.result) { $c = Text $q.result 15 'ink' $false; $c.Margin = '0,4,0,0'; [void]$s.Children.Add($c) }; if ($q.pick) { $c = Text $q.pick 14.5 'ink' $true; $c.Margin = '0,6,0,0'; [void]$s.Children.Add($c) }
  if ($q.links) { $c = New-Object Windows.Controls.WrapPanel; foreach ($l in $q.links) { $k = New-Link $l; $k.Margin = '0,0,14,0'; [void]$c.Children.Add($k) }; [void]$s.Children.Add($c) }
  [void]$d.Children.Add($s); $row.Child = $d; $row
}
$script:queue = New-Object Collections.Queue; $script:tiles = @{}; $script:deck = $null
function New-Cards($b) { $script:queue.Clear(); $script:tiles = @{}; $script:deck = New-Object Windows.Controls.WrapPanel; foreach ($s in $b.v) { $script:queue.Enqueue($s) }; if (-not $script:queue.Count) { $t = Text $b.none 15 'quiet' $false; $t.Margin = '0,18'; return $t }; Add-Cards 12; $script:deck }
function Add-Cards([int]$n) {
  while ($n-- -gt 0 -and $script:queue.Count) {
    $s = $script:queue.Dequeue(); $g = New-Object Windows.Controls.Grid; $c = New-Object Windows.Controls.Button; $c.Style = $w.FindResource('Tile'); $c.Tag = "card $($s.id)"; $z = New-Object Windows.Controls.StackPanel; $f = $script:view.pics.($s.id); if (-not $f) { $f = $s.pic }; $box = New-Frame $f $s.t 0 98 14; $box.BorderThickness = 0
    $a = One-Line (Text $s.t 14.5 'ink' $true); $a.Margin = '2,6,0,0'; [void]$z.Children.Add($box); [void]$z.Children.Add($a); if ($s.sub) { $o = One-Line (Text $s.sub 13 'quiet' $false); $o.Margin = '2,0,0,2'; [void]$z.Children.Add($o) }
    $c.Content = $z; $c.ToolTip = $s.t; Named $c ([string]$s.t); $c.Add_Click($press); [void]$g.Children.Add($c); $k = $null
    if ($s.tick -ne $null) { $k = New-Object Windows.Controls.Primitives.ToggleButton; $k.Style = $w.FindResource('Tick'); $k.Tag = "tick $($s.id)"; $k.IsChecked = [bool]$s.tick; $k.HorizontalAlignment = 'Right'; $k.VerticalAlignment = 'Top'; $k.Margin = '0,8,20,0'; Named $k "+ $($s.t)"; $k.Add_Click($press); [void]$g.Children.Add($k) }
    if ($s.play) { $q = New-Button @("!play $($s.play)", [string][char]0x25B6, 0); $q.HorizontalAlignment = 'Left'; $q.VerticalAlignment = 'Top'; $q.Margin = '12,52,0,0'; Named $q "$([char]0x25B6) $($s.t)"; [void]$g.Children.Add($q) }
    $script:tiles[[string]$s.id] = @{ box = $box; tick = $k; done = $box.Child -eq $null }; [void]$script:deck.Children.Add($g)
  }
}
function New-Switch($b) {
  $row = New-Object Windows.Controls.Border; Ref $row ([Windows.Controls.Border]::BorderBrushProperty) 'line'; $row.BorderThickness = '0,1,0,0'; $row.Padding = '0,12,0,12'; $d = New-Object Windows.Controls.DockPanel
  if ($b.k -eq 'switch') { $r = New-Object Windows.Controls.CheckBox; $r.Tag = [string]$b.act; $r.IsChecked = [bool]$b.on; Named $r ([string]$b.t); $r.Add_Click($press) }
  elseif ($b.drops) { $r = New-Object Windows.Controls.StackPanel; $r.Orientation = 'Horizontal'; foreach ($o in $b.v) { $q = New-Object Windows.Controls.RadioButton; $q.GroupName = 'look'; $q.Style = $w.FindResource('Drop'); $q.Margin = '10,0,0,0'; Use-Skin $q $o[0]; $q.Tag = "$($b.act) $($o[0])"; $q.IsChecked = [bool]$o[2]; $q.ToolTip = $o[1]; Named $q ([string]$o[1]); $q.Add_Click($press); [void]$r.Children.Add($q) } }
  elseif ($b.lines) { $r = New-Object Windows.Controls.WrapPanel; foreach ($o in $b.v) { [void]$r.Children.Add((New-Button @("$($b.act) $($o[0])", $o[1], 0))) } }
  else { $r = New-Pill $false; Fill-Pill $r $b.v $b.act $false }
  if ($b.k -eq 'switch' -or $b.side) { $r.Margin = '18,0,0,0'; $r.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($r, 'Right') } else { $r.Margin = '0,10,0,0'; $r.HorizontalAlignment = 'Left'; [Windows.Controls.DockPanel]::SetDock($r, 'Bottom') }
  $s = New-Object Windows.Controls.StackPanel; $s.VerticalAlignment = 'Center'; [void]$s.Children.Add((Text $b.t 16.5 'ink' $true)); if ($b.sub) { $c = Text $b.sub 14 'quiet' $false; $c.Margin = '0,3,0,0'; [void]$s.Children.Add($c) }; if ($b.note) { $c = Text $b.note 14 'ink' $true; $c.Margin = '0,5,0,0'; [void]$s.Children.Add($c) }
  [void]$d.Children.Add($r); [void]$d.Children.Add($s); $row.Child = $d; $row
}
$script:screen = $null; $script:film = $null; $script:rolled = 0; $script:frame = 0
function Start-Film($f) { if (-not $script:screen -or $script:screen.id -ne $f.id -or $script:film -eq "$($f.sheet)") { return }; try { $b = (Picture-Of $f.sheet ($(if ($f.wide) { $f.wide } else { 320 }) * $f.cols)).Clone(); $b.ViewboxUnits = 'RelativeToBoundingBox'; $b.Viewbox = New-Object Windows.Rect 0, 0, (1 / $f.cols), (1 / $f.rows); $b.Stretch = 'Fill'; $script:screen.box.Background = $b; $script:screen.box.Child = $null; $script:film = "$($f.sheet)"; $script:roll = $f; $script:rolled = $clock.ElapsedMilliseconds; $script:frame = 0 } catch { } }
function Turn-Film { if ($script:film -and $script:screen) { $f = $script:roll; $n = [int][Math]::Floor(($clock.ElapsedMilliseconds - $script:rolled) / 1000 * $f.rate) % $f.frames; if ($n -ne $script:frame) { $script:frame = $n; $script:screen.box.Background.Viewbox = New-Object Windows.Rect (($n % $f.cols) / $f.cols), ([Math]::Floor($n / $f.cols) / $f.rows), (1 / $f.cols), (1 / $f.rows) } } }
. "$PSScriptRoot\stage.ps1"
function New-Block($b) {
  switch ([string]$b.k) {
    'text' { $t = Text $b.t $(if ($b.s) { $b.s } else { 15 }) $(if ($b.c) { $b.c } else { 'ink' }) $b.b; $t.Margin = "0,$(if ($b.m -ne $null) { $b.m } else { 4 }),0,0"; if ($b.t.Contains("`n") -and $b.s -lt 20) { $t.LineHeight = 24 }; $t; break }
    'box' {
      $z = New-Object Windows.Controls.Border; $z.CornerRadius = 16; Ref $z ([Windows.Controls.Border]::BackgroundProperty) 'soft'; $z.BorderThickness = 2; $z.BorderBrush = [Windows.Media.Brushes]::Transparent; if ($b.bad) { Ref $z ([Windows.Controls.Border]::BorderBrushProperty) 'ring' }; $z.Padding = '15,10,12,10'; $z.Margin = '0,6,0,8'; $d = New-Object Windows.Controls.DockPanel
      if ($b.shut) { $q = New-Button @([string]$b.shut, [string][char]0x2715, 3); $q.Margin = '8,-6,0,0'; $q.VerticalAlignment = 'Top'; [Windows.Controls.DockPanel]::SetDock($q, 'Right'); [void]$d.Children.Add($q) }
      if ($b.do) { $r = New-Object Windows.Controls.WrapPanel; $r.Margin = '0,8,0,-6'; foreach ($a in $b.do) { [void]$r.Children.Add((New-Button $a)) }; [Windows.Controls.DockPanel]::SetDock($r, 'Bottom'); [void]$d.Children.Add($r) }
      $t = Text $b.t 15 'ink' $b.b; $t.LineHeight = 22; [void]$d.Children.Add($t); $z.Child = $d; $z; break
    }
    'do' { $r = New-Object Windows.Controls.WrapPanel; $r.Margin = '0,10,0,0'; foreach ($a in $b.b) { [void]$r.Children.Add((New-Button $a)) }; $r; break }
    'chips' { $d = New-Object Windows.Controls.DockPanel; $d.Margin = '0,4,0,8'; $d.LastChildFill = $false; $p = New-Pill $true; Fill-Pill $p $b.v $b.act $b.many; if ($b.help) { $q = New-Button @([string]$b.help[0], '?', $(if ($b.help[1]) { 1 } else { 0 })); $q.Margin = '8,0,0,0'; $q.VerticalAlignment = 'Top'; [Windows.Controls.DockPanel]::SetDock($q, 'Right'); [void]$d.Children.Add($q); $p.MaxWidth = [Math]::Max(300.0, $w.Width - 208.0) }; [void]$d.Children.Add($p); $d; break }
    'field' { $t = New-Field $b; $t.Margin = '0,6,0,6'; $t; break }
    'bar' { $r = New-Object Windows.Controls.WrapPanel; $r.Margin = '0,0,0,2'; $t = New-Field $b.field; $t.Margin = '0,0,8,6'; [void]$r.Children.Add($t); foreach ($a in $b.b) { [void]$r.Children.Add((New-Button $a)) }; $r; break }
    'two' { $r = New-Object Windows.Controls.Primitives.UniformGrid; $r.Rows = 1; foreach ($q in $b.in) { $t = New-Block $q; $t.Margin = '0,4,8,4'; [void]$r.Children.Add($t) }; $r; break }
    'pair' { $d = New-Object Windows.Controls.DockPanel; $d.Margin = '0,10,0,0'; $r = New-Object Windows.Controls.StackPanel; $r.Orientation = 'Horizontal'; $r.VerticalAlignment = 'Center'; foreach ($a in $b.b) { $q = New-Button $a; $q.Margin = '8,0,0,0'; [void]$r.Children.Add($q) }; [Windows.Controls.DockPanel]::SetDock($r, 'Right'); [void]$d.Children.Add($r)
      $s = New-Object Windows.Controls.WrapPanel; $s.VerticalAlignment = 'Center'; if ($b.l) { $t = Text $b.l 14 'quiet' $false; $t.VerticalAlignment = 'Center'; $t.Margin = '0,0,14,0'; [void]$s.Children.Add($t) }; foreach ($l in $b.links) { [void]$s.Children.Add((New-Link $l)) }; [void]$d.Children.Add($s); $d; break }
    'state' { $d = New-Object Windows.Controls.DockPanel; $d.Margin = '0,8,0,6'; $d.LastChildFill = $false; $t = Text $b.l 14 'quiet' $false; $t.VerticalAlignment = 'Center'; [void]$d.Children.Add($t); $z = New-Object Windows.Controls.Border; $z.CornerRadius = 12; $z.Padding = '11,3'; $z.BorderThickness = 1.5; Ref $z ([Windows.Controls.Border]::BorderBrushProperty) 'line'; Ref $z ([Windows.Controls.Border]::BackgroundProperty) $(if ($b.on) { 'fill' } else { 'soft' }); $z.Child = Text $b.r 13.5 $(if ($b.on) { 'onfill' } else { 'ink' }) $true; [Windows.Controls.DockPanel]::SetDock($z, 'Right'); [void]$d.Children.Add($z); $d; break }
    'steps' { # one piece for each step: full = done, striped = skipped, empty = not done. The ring is where the user is looking, which says nothing about being done
      $g1 = New-Object Windows.Controls.Primitives.UniformGrid; $g1.Rows = 1; $g1.Margin = '-3,0,-3,0'; $i = 0
      foreach ($q in $b.v) {
        $i++; $z = New-Object Windows.Controls.Border; $z.Height = 12; $z.CornerRadius = 6; $z.Margin = '3,0,3,0'; $z.Cursor = 'Hand'; $z.Tag = [string]$q[0]; $z.ToolTip = "$i. $($q[2])"; $z.BorderThickness = $(if ($i -eq $b.at) { 2.5 } else { 1.5 }); Ref $z ([Windows.Controls.Border]::BorderBrushProperty) $(if ($i -eq $b.at) { 'ink' } else { 'line' })
        if ($q[1] -eq 'done') { Ref $z ([Windows.Controls.Border]::BackgroundProperty) 'fill' } elseif ($q[1] -eq 'skip') { $c = $w.Resources['line'].Color; $n = [Windows.Media.Color]::FromArgb(0, $c.R, $c.G, $c.B); $g = New-Object Windows.Media.LinearGradientBrush; $g.MappingMode = 'Absolute'; $g.SpreadMethod = 'Repeat'; $g.StartPoint = '0,0'; $g.EndPoint = '5,5'; foreach ($s in @($c, 0), @($c, 0.45), @($n, 0.45), @($n, 1)) { $g.GradientStops.Add((New-Object Windows.Media.GradientStop $s[0], $s[1])) }; $z.Background = $g } else { $z.Background = [Windows.Media.Brushes]::Transparent }
        $z.Add_MouseLeftButtonUp($press); [void]$g1.Children.Add($z)
      }; $g1; break
    }
    'lines' { $s = New-Object Windows.Controls.StackPanel; $s.Margin = '0,12,0,0'; foreach ($l in $b.v) { $r = New-Object Windows.Controls.DockPanel; $r.Margin = '0,0,0,7'; [void]$r.Children.Add((New-Mark $l[0])); if ($l[2]) { $z = Text $l[2] 14 'quiet' $false; $z.Margin = '12,1,0,0'; [Windows.Controls.DockPanel]::SetDock($z, 'Right'); [void]$r.Children.Add($z) }; [void]$r.Children.Add((Text $l[1] 15.5 'ink' ($l[0] -eq 'now'))); [void]$s.Children.Add($r) }; $s; break }
    'row' { New-Row $b; break }
    'cards' { New-Cards $b; break }
    'item' { $q = New-Object Windows.Controls.Button; $q.Style = $w.FindResource('Wide'); $q.Tag = [string]$b.act; $s = New-Object Windows.Controls.StackPanel; [void]$s.Children.Add((One-Line (Text $(if ($b.on) { [char]0x25CF + ' ' + $b.t } else { $b.t }) 16 'ink' $true))); if ($b.sub) { [void]$s.Children.Add((One-Line (Text $b.sub 13.5 'quiet' $false))) }; $q.Content = $s; Named $q ([string]$b.t); $q.Add_Click($press); $q; break }
    'fold' { $s = New-Object Windows.Controls.StackPanel; $q = New-Object Windows.Controls.Button; $q.Style = $w.FindResource('Wide'); $q.Tag = [string]$b.act; $d = New-Object Windows.Controls.DockPanel; $r = Text $b.sub 13.5 'quiet' $false; $r.VerticalAlignment = 'Center'; $r.Margin = '12,0,0,0'; [Windows.Controls.DockPanel]::SetDock($r, 'Right'); [void]$d.Children.Add($r); [void]$d.Children.Add((One-Line (Text ($(if ($b.open) { [char]0x25BE } else { [char]0x25B8 }) + '  ' + $b.t) 15.5 'ink' $true))); $q.Content = $d; Named $q ([string]$b.t); $q.Add_Click($press); [void]$s.Children.Add($q)
      if ($b.open) { $z = New-Object Windows.Controls.StackPanel; $z.Margin = '14,0,0,8'; foreach ($c in $b.in) { [void]$z.Children.Add((New-Block $c)) }; [void]$s.Children.Add($z) }; $s; break }
    { $_ -in 'switch', 'choice' } { New-Switch $b; break }
    'film' { $z = New-Frame $b.pic $b.alt $(if ($b.w) { $b.w } else { 384 }) $(if ($b.h) { $b.h } else { 216 }) 20; $z.CornerRadius = 16; $z.Margin = '0,10,0,0'; $script:screen = @{ id = [string]$b.id; box = $z }; $script:film = $null; $z; break }
    'cols' { $g = New-Object Windows.Controls.DockPanel; $g.Margin = '0,4,0,0'; $l = New-Object Windows.Controls.StackPanel; $l.VerticalAlignment = 'Top'; $l.Margin = '0,0,22,0'; if ($b.lw) { $l.Width = $b.lw }; foreach ($c in $b.l) { [void]$l.Children.Add((New-Block $c)) }; $r = New-Object Windows.Controls.StackPanel; foreach ($c in $b.r) { [void]$r.Children.Add((New-Block $c)) }; [void]$g.Children.Add($l); [void]$g.Children.Add($r); $g; break }
    'slider' { $d = New-Object Windows.Controls.DockPanel; $d.Margin = '0,6,0,6'; $t = Text $b.t 14.5 'ink' $true; $t.Width = 130; $t.VerticalAlignment = 'Center'; [void]$d.Children.Add($t); $s = New-Object Windows.Controls.Slider; $s.Minimum = $b.min; $s.Maximum = $b.max; $s.Value = $b.v; $s.Tag = [string]$b.act; $s.IsMoveToPointEnabled = $true; $s.VerticalAlignment = 'Center'; Named $s ([string]$b.t); $s.Add_PreviewMouseLeftButtonUp({ Do-Act $this.Tag ($this.Value.ToString([Globalization.CultureInfo]::InvariantCulture)) }); [void]$d.Children.Add($s); $d; break }
    'stage' { New-Stage $b; break }
    'span' { New-Span $b; break }
    default { New-Object Windows.Controls.Border }
  }
}
$script:keys = @{}; $script:raw = ''; $script:turn = -1; $script:page = ''; $script:left = $null; $script:gone = 0
function Draw-Part([string]$name, $list, [bool]$answered) {
  $p = $e[$name]; $key = [string]$script:view.keys.($name.ToLower()); if ($script:keys[$name] -ceq $key -or ($name -in 'Body', 'Foot' -and (($script:st -and $script:st.hold) -or ($script:sp -and $script:sp.hold)))) { return }
  $on = $null; $caret = 0; $f = [Windows.Input.Keyboard]::FocusedElement; if ($f -is [Windows.Controls.TextBox] -and $f.Tag.id -and $p.IsAncestorOf($f)) { if (-not $answered) { $script:raw = ''; if ($name -eq 'Body') { Follow-Stage $list }; return }; $on = [string]$f.Tag.id; $caret = $f.CaretIndex }   # never under the hands of somebody who is writing
  $script:keys[$name] = $key; $at = $e.Scroll.VerticalOffset; $p.Children.Clear(); if ($name -eq 'Body') { $script:queue.Clear(); $script:tiles = @{} }
  foreach ($b in $list) { try { [void]$p.Children.Add((New-Block $b)) } catch { [void]$p.Children.Add((Text "$($b.k): $_" 13 'quiet' $false)) } }
  if ($on -and $script:fields[$on]) { $t = $script:fields[$on]; [void]$t.Focus(); $t.CaretIndex = [Math]::Min($caret, $t.Text.Length) }; if ($name -eq 'Body') { if ($script:page -ceq $script:view.page) { $e.Scroll.ScrollToVerticalOffset($at) } else { $e.Scroll.ScrollToTop() }; $script:page = [string]$script:view.page }
}
function Set-Lit($q) { $s = New-Object Windows.Media.Effects.DropShadowEffect; $s.ShadowDepth = 0; $s.BlurRadius = 26; $s.Color = (Get-Skin $script:Skin | ForEach-Object { Color-Of $_.top }); $q.Effect = $s; $a = New-Object Windows.Media.Animation.DoubleAnimation 0.35, 1, (New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(700))); $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $q.BeginAnimation([Windows.UIElement]::OpacityProperty, $a) }
function Draw-Head($h) {
  $k = [string]$script:view.keys.head; if ($script:keys.head -ceq $k) { return }; $script:keys.head = $k; $e.Head.Text = $h.line; $e.Head.ToolTip = $h.line; $e.Swap.Content = $h.swap; See $e.Swap $h.swap
  $p = New-Pill $false; foreach ($t in $h.tabs) { $r = New-Object Windows.Controls.RadioButton; $r.GroupName = 'page'; $r.Style = $w.FindResource('Half'); $r.FontSize = 15; $r.Tag = "page $($t[0])"; $r.Content = "$($t[1])$(if ($t[2]) { "  $($t[2])" })"; $r.IsChecked = [bool]$t[3]; Named $r ([string]$t[1]); $r.Add_Click($press); if ($h.lit -ceq $r.Tag) { Set-Lit $r }; [void]$p.Child.Children.Add($r) }; $e.Tabs.Child = $p
  $e.Icons.Children.Clear(); foreach ($i in @($h.icons) + , @('min', 'min', $h.tips.min) + , @('close', 'close', $h.tips.close)) {
    $b = New-Object Windows.Controls.Button; $b.Style = $w.FindResource('Round'); $b.Tag = [string]$i[0]; $b.ToolTip = $i[2]; Named $b ([string]$i[2]); $b.Content = $(if ($i[1] -eq 'lesson') { '?' } elseif ($i[1] -eq 'gear') { [string][char]0x2699 } elseif ($i[1] -eq 'min') { [string][char]0x2013 } else { [string][char]0x2715 })
    $b.Add_Click({ if ($this.Tag -eq 'min') { Send-Fields; $w.WindowState = 'Minimized' } elseif ($this.Tag -eq 'close') { Close-Panel } else { Do-Act $this.Tag } }); if ($h.lit -ceq $b.Tag) { Set-Lit $b }; [void]$e.Icons.Children.Add($b)
  }
}
function Fit { # the middle part scrolls; the rest is always on the screen
  $a = [Windows.SystemParameters]::WorkArea; $m = $a.Height - 156 - $e.Bar.ActualHeight - $e.Tabs.ActualHeight - $e.Top.ActualHeight - $e.Foot.ActualHeight; $e.Scroll.MaxHeight = [Math]::Max(150, [Math]::Min(640, $m))
}
foreach ($k in 'Top', 'Foot', 'Bar') { $e[$k].Add_SizeChanged({ Fit }) }; Fit
function Draw-View($o) {
  $script:view = $o; $answered = $o.turn -ne $script:turn; if ($answered) { $script:turn = $o.turn; $script:waiting = $null; $e.All.Opacity = 1 }
  if ($o.skin -ne $script:Skin) { Set-Look $o.skin }
  $wide = if ($o.wide) { [Math]::Min(940, [Windows.SystemParameters]::WorkArea.Width) } else { 600 }; if ($w.Width -ne $wide) { $l = $w.Left - ($wide - $w.Width) / 2; $w.Width = $wide; if (-not [double]::IsNaN($l)) { $a = [Windows.SystemParameters]::WorkArea; $w.Left = [Math]::Max($a.Left - 34, [Math]::Min($l, $a.Right + 34 - $wide)) }; $w.UpdateLayout() }
  Draw-Head $o.head; Draw-Part 'Top' $o.top $answered; Draw-Part 'Body' $o.body $answered; Draw-Part 'Foot' $o.foot $answered
  if ($script:tiles.Count) { foreach ($b in $o.body) { if ($b.k -eq 'cards') { foreach ($s in $b.v) { $t = $script:tiles[[string]$s.id]; if ($t -and $t.tick) { $t.tick.IsChecked = [bool]$s.tick } } } } }
  if ($o.film -and $script:screen) { Start-Film $o.film }; $w.Topmost = [bool]$o.front   # while Zako works in CapCut, that window has to be in front of this one
  if ($script:left -eq $null) { $script:left = $o.leave } elseif ($o.leave -ne $script:left) { $script:left = $o.leave; $script:gone = $clock.ElapsedMilliseconds + 1700 }
}
function Late-Pictures { foreach ($k in $script:tiles.Keys) { $t = $script:tiles[$k]; if (-not $t.done) { $f = $script:view.pics.$k; if ($f) { $t.done = $true; try { $t.box.Background = Picture-Of $f 280; $t.box.Child = $null } catch { } } } }; if ($script:screen -and -not $script:film -and $script:screen.box.Child) { $f = $script:view.pics.($script:screen.id); if ($f) { try { $script:screen.box.Background = Picture-Of $f 768; $script:screen.box.Child = $null } catch { } } } }
$e.Swap.Add_Click({ Do-Act 'open pick' }); $e.Bar.Add_MouseLeftButtonDown({ try { $w.DragMove() } catch { } }); $w.Add_KeyDown({ if ($_.Key -eq 'Escape') { Put-Away } })
$script:shown = -not $Hidden; $script:orphan = 0; $float = Join-Path $env:TEMP 'zako-capcut-button.on'
function Put-Away { Send-Fields; $script:gone = 0; if ($script:player) { $script:player.Stop() }; if ($Guide -and [IO.File]::Exists($float)) { if ($script:shown) { $script:shown = $false; $w.Hide(); if ($glass) { $glass.Stop() } } } else { $w.WindowState = 'Minimized' } }
function Close-Panel { Send-Fields; Say 'do closed'; if ($Guide -and [IO.File]::Exists($float)) { Put-Away } else { $w.Close() } }
function Show-Panel { $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; if ($w.WindowState -eq 'Minimized') { $w.WindowState = 'Normal' }; if (-not $script:shown) { $script:shown = $true; if ($glass -and $h -ne [IntPtr]::Zero) { $glass.Start('', $false) }; $w.Show() }; $w.Topmost = $true; [P]::Front((New-Object Windows.Interop.WindowInteropHelper $w).Handle) }
$w.Add_StateChanged({ if ($glass -and $script:shown) { if ($w.WindowState -eq 'Minimized') { $glass.Stop() } else { $glass.Start('', $false) } } })
$look = {
  if ($Guide) {
    if ([IO.File]::Exists("$Guide.quit")) { try { [IO.File]::Delete("$Guide.quit") } catch { }; $w.Close(); return }
    if ([IO.File]::Exists("$Guide.hide")) { try { [IO.File]::Delete("$Guide.hide") } catch { }; Put-Away }
    if ([IO.File]::Exists("$Guide.show")) { try { [IO.File]::Delete("$Guide.show") } catch { }; Show-Panel }
    if ($Owner -and -not ($script:orphan++ % 20)) { try { [void][Diagnostics.Process]::GetProcessById($Owner) } catch { $w.Close(); return } }   # nobody would carry out what is pressed here
    if (-not $script:shown) { if ($script:orphan % 40 -eq 39 -and -not [IO.File]::Exists($float)) { $w.Close() }; return }
    if ($w.WindowState -eq 'Minimized') { return }
    Set-Over; $now = $clock.ElapsedMilliseconds
    foreach ($k in @($script:dirty.Keys)) { if ($now - $script:dirty[$k] -gt $(if ($script:fields[$k].Tag.live) { 300 } else { 700 })) { Send-Field $k } }
    try { $s = [IO.File]::ReadAllText($Guide) } catch { $s = '' }
    if ($s -and $s -cne $script:raw) { try { $o = $s | ConvertFrom-Json } catch { $o = $null }; if ($o) { $script:raw = $s; Draw-View $o } }   # half written: next time
    if ($script:waiting -ne $null) { if ($now - $script:waiting -gt 20000) { $script:waiting = $null; $e.All.Opacity = 1 } elseif ($now - $script:waiting -gt 350) { $e.All.Opacity = 0.62 } }
    if ($script:queue.Count) { Add-Cards 6 }; if ($script:view) { Late-Pictures }; Turn-Film; if ($script:gone -and $now -gt $script:gone) { Put-Away }
  }
}
& $look; $c = New-Object Windows.Threading.DispatcherTimer; $c.Interval = [TimeSpan]::FromMilliseconds(100); $c.Add_Tick($look); $c.Start()
$w.Add_SizeChanged({ $a = [Windows.SystemParameters]::WorkArea; $low = $a.Bottom + 34 - $w.ActualHeight; if ($w.Top -gt $low) { $w.Top = [Math]::Max($a.Top - 34, $low) } })
$w.Add_SourceInitialized({ if ($glass) { $glass.Start('', $false) } })
$w.Add_ContentRendered({ [P]::Front((New-Object Windows.Interop.WindowInteropHelper $w).Handle) })
$w.Add_Closed({ [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() }); if ($script:shown) { $w.Show() }
try { [Windows.Threading.Dispatcher]::Run() } finally { $c.Stop(); if ($glass) { $glass.Stop() }; if ($Guide) { try { [IO.File]::Delete("$Guide.on") } catch { } }; $lock.ReleaseMutex() }
