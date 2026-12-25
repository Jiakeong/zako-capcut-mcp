# A glass-style question shown before Claude opens, closes or clicks in CapCut. Prints "allow" only if the user presses Allow.
param([string]$Kind = 'open', [string]$Detail64 = '', [int]$Seconds = 45, [string]$Test = '', [string]$Lang = 'en', [string]$Skin = 'amber')
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class A {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }
}
'@
[A]::Dpi()
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing, System.Windows.Forms
. "$PSScriptRoot\skin.ps1"
$detail = if ($Detail64) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Detail64)) } else { '' }
$t = @{ open = 'Let Claude open CapCut?'; close = 'Let Claude close CapCut?'; click = 'Let Claude click in CapCut?'; live = 'Start live editing with Claude?'; voice = 'Let Zako listen to your microphone?'; yes = 'Allow'; no = "Don't allow"; wait = 's left. No answer means no.' }
if ($Lang -eq 'zh') { $t = '{"open": "\u8ba9 Claude \u6253\u5f00 CapCut\uff1f", "close": "\u8ba9 Claude \u5173\u95ed CapCut\uff1f", "click": "\u8ba9 Claude \u70b9\u51fb CapCut\uff1f", "live": "\u8ba9 Claude \u5f00\u59cb\u6539\u8fd9\u4e2a\u9879\u76ee\uff1f", "voice": "\u8ba9 Zako \u5f00\u9ea6\u514b\u98ce\u542c\u4f60\u8bb2\uff1f", "yes": "\u5141\u8bb8", "no": "\u4e0d\u5141\u8bb8", "wait": "\u79d2\u540e\u6ca1\u56de\u7b54\uff0c\u5c31\u5f53\u4f5c\u4e0d\u5141\u8bb8\u3002"}' | ConvertFrom-Json }
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako CapCut" Width="560" Height="356" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" WindowStartupLocation="Manual" Left="-9000" Top="-9000" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="Height" Value="44"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="{DynamicResource ink}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Background" Value="{DynamicResource soft}"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Grid><Border x:Name="b" CornerRadius="22" Background="{TemplateBinding Background}" BorderThickness="1"><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#99FFFFFF" Offset="0"/><GradientStop Color="#1AFFFFFF" Offset=".6"/><GradientStop Color="#40FFFFFF" Offset="1"/></LinearGradientBrush></Border.BorderBrush></Border><Border x:Name="h" CornerRadius="22" Background="White" Opacity="0"/><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Grid>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="h" Property="Opacity" Value=".12"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="h" Property="Opacity" Value=".22"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="2"/><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource ink}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid x:Name="Root" Opacity="0" RenderTransformOrigin=".5,.5"><Grid.RenderTransform><ScaleTransform x:Name="Pop" ScaleX=".94" ScaleY=".94"/></Grid.RenderTransform>
  <Border x:Name="Plain" Margin="74" CornerRadius="38" Background="{DynamicResource card}" BorderBrush="{DynamicResource edge}" BorderThickness="2" Visibility="Collapsed"/>
  <Rectangle x:Name="Pane" Fill="White"/>
  <Grid Margin="74" x:Name="Card">
   <Grid Margin="28,24,28,22"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock x:Name="Ask" Foreground="{DynamicResource ink}" FontSize="20" FontWeight="SemiBold" TextAlignment="Center"><TextBlock.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="6" Opacity=".6" Color="White"/></TextBlock.Effect></TextBlock>
    <TextBlock x:Name="What" Grid.Row="1" Foreground="{DynamicResource ink}" FontSize="14" TextAlignment="Center" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" VerticalAlignment="Center" MaxHeight="42" Margin="0,4"><TextBlock.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="6" Opacity=".6" Color="White"/></TextBlock.Effect></TextBlock>
    <Grid Grid.Row="2"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="12"/><ColumnDefinition/></Grid.ColumnDefinitions><Button x:Name="No"/><Button x:Name="Yes" Grid.Column="2" Background="{DynamicResource main}" Foreground="{DynamicResource onmain}"/></Grid>
    <TextBlock x:Name="Left" Grid.Row="3" Foreground="{DynamicResource ink}" FontSize="12" TextAlignment="Center" Margin="0,9,0,0"><TextBlock.Effect><DropShadowEffect ShadowDepth="0" BlurRadius="6" Opacity=".6" Color="White"/></TextBlock.Effect></TextBlock>
   </Grid></Grid></Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pop', 'Card', 'Pane', 'Plain', 'Ask', 'What', 'No', 'Yes', 'Left') { $e[$n] = $w.FindName($n) }
$glass = $null
try { if ([Windows.Media.RenderCapability]::IsPixelShaderVersionSupported(3, 0)) { Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\glass.cs")) -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml; $glass = New-Object Glass $w, $e.Pane; $glass.Y = 178; $glass.ToW = 206; $glass.ToH = 104; $glass.Round = 38; $glass.Light = 0.6; $glass.Content = $e.Card; Set-Glass $glass $Skin } } catch { $glass = $null }
Use-Skin $w $Skin
if (-not $glass) { $e.Pane.Visibility = 'Collapsed'; $e.Plain.Visibility = 'Visible'; if ((Get-Skin $Skin).dark) { foreach ($n in 'Ask', 'What', 'Left') { $e[$n].Effect = $null } } }
$e.Ask.Text = $t.$Kind; $e.What.Text = $detail; $e.No.Content = $t.no; $e.Yes.Content = $t.yes
$script:answer = 'deny'; $script:shown = $null
$e.No.Add_Click({ $w.Close() })
$e.Yes.Add_Click({ if ($script:shown -and ((Get-Date) - $script:shown).TotalMilliseconds -gt 600) { $script:answer = 'allow'; $w.Close() } })   # ignores a click already on its way when the question appeared
$w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.Close() } })
$w.Add_SourceInitialized({
  $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle
  [void][A]::SetWindowLong($h, -20, ([A]::GetWindowLong($h, -20) -bor 0x80))
  $r = New-Object A+R; $area = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $cx = $area.X + $area.Width / 2; $cy = $area.Y + $area.Height / 2
  $cap = Get-Process -Name CapCut -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and -not [A]::IsIconic($_.MainWindowHandle) } | Select-Object -First 1
  if ($cap -and [A]::GetWindowRect($cap.MainWindowHandle, [ref]$r) -and $r.Rt - $r.L -gt 400) { $cx = ($r.L + $r.Rt) / 2; $cy = ($r.T + $r.B) / 2 }
  [void][A]::SetWindowPos($h, [IntPtr]::Zero, [int]($cx - 50), [int]($cy - 50), 0, 0, 0x15)
  $m = [Windows.PresentationSource]::FromVisual($w).CompositionTarget.TransformToDevice; $pw = [int]($w.Width * $m.M11); $ph = [int]($w.Height * $m.M22); $px = [int]($cx - $pw / 2); $py = [int]($cy - $ph / 2)
  [void][A]::SetWindowPos($h, [IntPtr](-1), $px, $py, $pw, $ph, 0x10)
  if ($glass) { $glass.Start($Test, $true) }   # one picture of what is behind, taken before it shows; it stays in memory only
  if ($glass -and $glass.Dark) {   # white words over something dark
    $c = { param($h) New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($h)) }
    foreach ($n in 'Ask', 'What', 'Left') { $e[$n].Foreground = & $c '#FFFFFF'; $e[$n].Effect.Color = [Windows.Media.Color]::FromRgb(30, 16, 6) }
    $e.No.Background = & $c '#38FFFFFF'; $e.No.Foreground = & $c '#FFFFFF'; if (-not (Get-Skin $Skin).dark) { $e.Yes.Background = & $c '#F2FFFFFF'; $e.Yes.Foreground = & $c '#2A2A2A' }
  }
})
$w.Add_ContentRendered({
  $script:shown = Get-Date
  $fast = New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(260)); $ease = New-Object Windows.Media.Animation.CubicEase
  $e.Root.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation 0, 1, $fast))
  foreach ($p in [Windows.Media.ScaleTransform]::ScaleXProperty, [Windows.Media.ScaleTransform]::ScaleYProperty) { $a = New-Object Windows.Media.Animation.DoubleAnimation 0.94, 1, $fast; $a.EasingFunction = $ease; $e.Pop.BeginAnimation($p, $a) }
})
$end = (Get-Date).AddSeconds($Seconds); $tick = New-Object Windows.Threading.DispatcherTimer; $tick.Interval = [TimeSpan]::FromMilliseconds(250)
$show = { $s = [Math]::Ceiling(($end - (Get-Date)).TotalSeconds); if ($s -le 0) { $script:answer = 'timeout'; $w.Close() } else { $e.Left.Text = "$s $($t.wait)" } }
$tick.Add_Tick($show); & $show; $tick.Start()
[void]$w.ShowDialog(); $tick.Stop(); if ($glass) { $glass.Stop() }
Write-Output $script:answer
