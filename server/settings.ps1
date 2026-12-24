# Zako's settings panel: a white card with switches. Prints "voice on", "click off" and so on when one is moved; panel.mjs carries it out.
# While voice is on and its speech model is not here yet, it shows how far the download is.
param([string]$State = '', [string]$Speech = '', [string]$Model = '', [ValidateSet('en', 'zh')][string]$Lang = 'en')
$ErrorActionPreference = 'Stop'
Add-Type 'using System; using System.Runtime.InteropServices; public static class P { [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
  public static void Front(IntPtr h) { uint a = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), b = GetCurrentThreadId(); if (a != b) AttachThreadInput(b, a, true); SetForegroundWindow(h); if (a != b) AttachThreadInput(b, a, false); } }'
$lock = New-Object Threading.Mutex $false, 'ZakoCapcutSettings'; $mine = $false; try { $mine = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
if (-not $mine) { $h = [P]::FindWindow($null, 'Zako settings'); if ($h -ne [IntPtr]::Zero) { [P]::Front($h) }; exit 0 }   # one panel is enough
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako settings" Width="560" SizeToContent="Height" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ResizeMode="NoResize" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Window.Resources>
  <Style TargetType="CheckBox"><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
   <Grid Width="52" Height="30" Background="Transparent"><Border x:Name="Off" CornerRadius="15" Background="#D9D9D9"/><Border x:Name="On" CornerRadius="15" Opacity="0"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F6A630" Offset="0"/><GradientStop Color="#FBD65A" Offset="1"/></LinearGradientBrush></Border.Background></Border><Border x:Name="Ring" CornerRadius="15" BorderThickness="0" BorderBrush="#2A2A2A"/>
    <Ellipse Width="24" Height="24" Fill="White" HorizontalAlignment="Left" Margin="3,0,0,0"><Ellipse.RenderTransform><TranslateTransform x:Name="Slide"/></Ellipse.RenderTransform></Ellipse></Grid>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Slide" Storyboard.TargetProperty="X" To="22" Duration="0:0:0.16"/><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Slide" Storyboard.TargetProperty="X" To="0" Duration="0:0:0.16"/><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Ring" Property="BorderThickness" Value="2"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Half" TargetType="RadioButton"><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="#2A2A2A"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton"><Border x:Name="b" CornerRadius="14" Height="28" Padding="14,0" Background="Transparent" BorderThickness="0" BorderBrush="#2A2A2A"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F6A630" Offset="0"/><GradientStop Color="#FBD65A" Offset="1"/></LinearGradientBrush></Setter.Value></Setter></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="2"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid Margin="44">
  <Border CornerRadius="30" Background="White"><Border.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="42" Opacity=".55" Color="#F6B94A"/></Border.Effect></Border>
  <Border x:Name="Card" CornerRadius="30" Background="White" BorderThickness="1.5"><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F6A630" Offset="0"/><GradientStop Color="#FBE27A" Offset="1"/></LinearGradientBrush></Border.BorderBrush>
   <StackPanel Margin="30,24,30,24">
    <Grid x:Name="Bar" Background="Transparent" Cursor="SizeAll" Margin="0,0,0,8"><StackPanel Orientation="Horizontal"><Canvas Width="34" Height="30" Margin="0,0,10,0"><Ellipse Canvas.Left="9" Canvas.Top="3" Width="7" Height="7" Fill="#2A2A2A"/><Path Data="M6,16 C10,25 23,25 27,15" Stroke="#2A2A2A" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Canvas><TextBlock x:Name="Head" Foreground="#2A2A2A" FontSize="21" FontWeight="SemiBold" VerticalAlignment="Center"/></StackPanel>
     <Border x:Name="Close" Width="32" Height="32" CornerRadius="16" Background="#F1F1F1" Cursor="Hand" HorizontalAlignment="Right"><Path Data="M0,0 L9,9 M9,0 L0,9" Stroke="#2A2A2A" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border></Grid>
    <StackPanel x:Name="Rows"/>
    <TextBlock x:Name="Foot" Foreground="#6B6B6B" FontSize="12.5" TextWrapping="Wrap" Margin="0,14,0,0"/>
   </StackPanel></Border></Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x)); $e = @{}; foreach ($n in 'Bar', 'Head', 'Close', 'Rows', 'Foot') { $e[$n] = $w.FindName($n) }
# Chinese as codes, so that this file reads the same in every Windows language.
$all = @{ zh = '{"head": "Zako \u8bbe\u7f6e", "voice": ["\u8bed\u97f3", "\u7528\u8bb2\u7684\u6765\u6539\u7247\uff0c\u4e2d\u82f1\u6587\u6df7\u7740\u8bb2\u4e5f\u53ef\u4ee5\u3002\u7b2c\u4e00\u6b21\u6253\u5f00\u4f1a\u4e0b\u8f7d\u8bed\u97f3\u6a21\u578b\uff0c\u7ea6 135 MB\u3002\u58f0\u97f3\u53ea\u7559\u5728\u8fd9\u53f0\u7535\u8111\u3002"], "button": ["\u6f02\u6d6e\u6309\u94ae", "\u684c\u9762\u4e0a\u653e\u4e00\u4e2a\u5c0f Zako\u3002\u526a\u597d\u4e86\u6309\u5b83\uff0c\u6807\u8bb0\u8981\u6539\u7684\u5730\u65b9\uff0c\u5199\u4e0b\u8981\u6539\u4ec0\u4e48\u3002"], "click": ["\u70b9\u51fb CapCut \u4e0d\u7528\u95ee\u6211", "\u5bfc\u51fa\u3001\u5206\u4eab\u3001\u5220\u9664\u3001\u8d2d\u4e70\u8fd9\u7c7b\u6309\u94ae\uff0c\u5b83\u8fd8\u662f\u4e0d\u4f1a\u6309\u3002"], "open": ["\u6253\u5f00\u548c\u5173\u95ed CapCut \u4e0d\u7528\u95ee\u6211", "\u6539\u7247\u65f6\u8981\u5173\u6389\u518d\u6253\u5f00 CapCut\u3002"], "mic": ["\u5f00\u9ea6\u514b\u98ce\u4e0d\u7528\u95ee\u6211", "\u9ea6\u514b\u98ce\u5f00\u7740\u7684\u65f6\u5019\uff0c\u5c4f\u5e55\u4e0a\u4e00\u5b9a\u6709\u4e00\u76cf\u706f\u3002"], "foot": "\u6539\u4e86\u9a6c\u4e0a\u751f\u6548\u3002Claude \u8bbe\u7f6e\u91cc\u7684 Zako CapCut \u4e5f\u6709\u8fd9\u4e9b\u5f00\u5173\uff0c\u4ee5\u6700\u540e\u6539\u7684\u4e3a\u51c6\u3002", "ready": "\u53ef\u4ee5\u7528\u4e86", "start": "\u6b63\u5728\u51c6\u5907\u2026", "down": "\u6b63\u5728\u4e0b\u8f7d", "failed": "\u6ca1\u88c5\u597d\uff0c\u8bf7\u5173\u6389\u518d\u6253\u5f00\u3002", "language": ["\u8bed\u8a00", "\u9762\u677f\u3001\u706f\u3001\u6309\u94ae\u548c\u95ee\u9898\u7528\u7684\u8bed\u8a00\u3002"]}' | ConvertFrom-Json; en = '{"head": "Zako settings", "voice": ["Voice", "Edit by talking, also in mixed Chinese and English. The first time, a speech model of about 135 MB is downloaded. The sound stays on this computer."], "button": ["Floating button", "A small Zako on your desktop. Press it when your cut is ready, mark places and write what should change."], "click": ["Click in CapCut without asking", "Buttons such as export, share, delete or buy are still refused."], "open": ["Open and close CapCut without asking", "Editing closes CapCut and opens it again."], "mic": ["Open the microphone without asking", "A sign is always on screen while the microphone is open."], "foot": "Changes work at once. The same switches are in Claude, in the settings of Zako CapCut; the one changed last counts.", "ready": "Ready to use", "start": "Getting ready...", "down": "Downloading", "failed": "Not installed. Turn it off and on again.", "language": ["Language", "For this panel, the sign, the button and the questions on screen."]}' | ConvertFrom-Json }; $script:t = $all[$Lang]
$ink = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(42, 42, 42)); $quiet = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(107, 107, 107)); $line = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(238, 238, 238))
$script:texts = @{}; $script:pills = @{}; $script:switches = @{}; $script:loading = $true; $script:note = $null; $script:asked = [DateTime]::MinValue
function Text($s, $size, $brush, $bold) { $b = New-Object Windows.Controls.TextBlock; $b.Text = $s; $b.FontSize = $size; $b.Foreground = $brush; $b.TextWrapping = 'Wrap'; if ($bold) { $b.FontWeight = 'SemiBold' }; $b }
function Add-Row($k, $right) {
  $row = New-Object Windows.Controls.Border; $row.BorderBrush = $line; $row.BorderThickness = '0,1,0,0'; $row.Padding = '0,13,0,13'; $d = New-Object Windows.Controls.DockPanel; $right.Margin = '18,0,0,0'; [Windows.Controls.DockPanel]::SetDock($right, 'Right')
  $s = New-Object Windows.Controls.StackPanel; $s.VerticalAlignment = 'Center'; $a = Text '' 16 $ink $true; $b = Text '' 13 $quiet $false; $b.Margin = '0,3,0,0'; [void]$s.Children.Add($a); [void]$s.Children.Add($b); $script:texts[$k] = $a, $b
  if ($k -eq 'voice') { $script:note = Text '' 13 $ink $true; $script:note.Margin = '0,5,0,0'; $script:note.Visibility = 'Collapsed'; [void]$s.Children.Add($script:note) }
  [void]$d.Children.Add($right); [void]$d.Children.Add($s); $row.Child = $d; [void]$e.Rows.Children.Add($row); $row
}
# English or Chinese: two halves of one pill.
function Set-Language($l) {
  $script:t = $all[$l]; $e.Head.Text = $script:t.head; $e.Foot.Text = $script:t.foot
  foreach ($k in $script:texts.Keys) { $script:texts[$k][0].Text = ($script:t.$k)[0]; $script:texts[$k][1].Text = ($script:t.$k)[1]; if ($script:switches[$k]) { [Windows.Automation.AutomationProperties]::SetName($script:switches[$k], ($script:t.$k)[0]) } }
  foreach ($k in $script:pills.Keys) { $script:pills[$k].IsChecked = $k -eq $l }
}
$pill = New-Object Windows.Controls.Border; $pill.CornerRadius = 17; $pill.Background = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(241, 241, 241)); $pill.Padding = '3'; $pill.VerticalAlignment = 'Center'; $two = New-Object Windows.Controls.StackPanel; $two.Orientation = 'Horizontal'; $pill.Child = $two
foreach ($k in 'en', 'zh') {
  $r = New-Object Windows.Controls.RadioButton; $r.Tag = $k; $r.GroupName = 'language'; $r.Style = $w.FindResource('Half'); $r.Content = if ($k -eq 'zh') { [Regex]::Unescape('\u4e2d\u6587') } else { 'English' }
  $r.Add_Checked({ if (-not $script:loading) { Set-Language $this.Tag; & $look; [Console]::Out.WriteLine("language $($this.Tag)"); [Console]::Out.Flush() } }); $script:pills[$k] = $r; [void]$two.Children.Add($r)
}
[void](Add-Row 'language' $pill)
foreach ($k in 'voice', 'button', 'click', 'open', 'mic') {
  $c = New-Object Windows.Controls.CheckBox; $c.Tag = $k; $c.IsChecked = $State.Split('_') -contains $k
  $change = { if (-not $script:loading) { if ($this.Tag -eq 'voice') { $script:asked = Get-Date }; [Console]::Out.WriteLine("$($this.Tag) $(if ($this.IsChecked) { 'on' } else { 'off' })"); [Console]::Out.Flush() } }
  $c.Add_Checked($change); $c.Add_Unchecked($change); $script:switches[$k] = $c; $script:last = Add-Row $k $c
}
Set-Language $Lang
$script:loading = $false
$e.Bar.Add_MouseLeftButtonDown({ try { $w.DragMove() } catch { } }); $e.Close.Add_MouseLeftButtonDown({ $_.Handled = $true }); $e.Close.Add_MouseLeftButtonUp({ $w.Close() }); $w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.Close() } })
$look = {
  $m = ''
  if ($script:switches.voice.IsChecked) {
    if ([IO.File]::Exists([IO.Path]::Combine($Speech, $Model, 'ready'))) { $m = $script:t.ready }
    else {
      $s = $null; try { $s = [IO.File]::ReadAllText((Join-Path $Speech 'setup.json')) | ConvertFrom-Json } catch { }
      $m = if (-not $s -or $s.state -eq 'stopped' -or ($s.state -eq 'failed' -and ((Get-Date) - $script:asked).TotalSeconds -lt 3)) { $script:t.start } elseif ($s.state -eq 'failed') { $script:t.failed + ' ' + $s.error } elseif ($s.percent -ne $null) { $script:t.down + " $($s.percent)%" } else { $script:t.start }
    }
  }
  $script:note.Text = $m; $script:note.Visibility = if ($m) { 'Visible' } else { 'Collapsed' }; $script:switches.mic.IsEnabled = $script:switches.voice.IsChecked; $script:last.Opacity = if ($script:switches.voice.IsChecked) { 1 } else { 0.45 }
}
& $look; $c = New-Object Windows.Threading.DispatcherTimer; $c.Interval = [TimeSpan]::FromMilliseconds(500); $c.Add_Tick($look); $c.Start()
$w.Add_ContentRendered({ [P]::Front((New-Object Windows.Interop.WindowInteropHelper $w).Handle) })
try { [void]$w.ShowDialog() } finally { $c.Stop(); $lock.ReleaseMutex() }
