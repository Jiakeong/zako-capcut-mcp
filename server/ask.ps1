# A glass-style question shown before Claude opens, closes or clicks in CapCut. Prints "allow" only if the user presses Allow.
param([string]$Kind = 'open', [string]$Detail64 = '', [int]$Seconds = 45)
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
$detail = if ($Detail64) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Detail64)) } else { '' }
$t = @{ open = 'Let Claude open CapCut?'; close = 'Let Claude close CapCut?'; click = 'Let Claude click in CapCut?'; live = 'Start live editing with Claude?'; yes = 'Allow'; no = "Don't allow"; wait = 's left. No answer means no.' }
[xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Zako CapCut" Width="500" Height="296" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" WindowStartupLocation="Manual" Left="-9000" Top="-9000" FontFamily="Segoe UI Variable Display, Segoe UI, Microsoft YaHei UI" UseLayoutRounding="True">
 <Window.Resources>
  <LinearGradientBrush x:Key="Siri" StartPoint="0,0" EndPoint="1,1"><LinearGradientBrush.RelativeTransform><RotateTransform CenterX=".5" CenterY=".5"/></LinearGradientBrush.RelativeTransform>
   <GradientStop Color="#FF9640" Offset="0"/><GradientStop Color="#FF3A5C" Offset=".22"/><GradientStop Color="#F642BE" Offset=".4"/><GradientStop Color="#8C54FF" Offset=".6"/><GradientStop Color="#3A78FF" Offset=".8"/><GradientStop Color="#40D6FF" Offset="1"/></LinearGradientBrush>
  <Style TargetType="Button"><Setter Property="Height" Value="44"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="White"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Background" Value="#26FFFFFF"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Grid><Border x:Name="b" CornerRadius="22" Background="{TemplateBinding Background}" BorderThickness="1"><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#99FFFFFF" Offset="0"/><GradientStop Color="#1AFFFFFF" Offset=".6"/><GradientStop Color="#40FFFFFF" Offset="1"/></LinearGradientBrush></Border.BorderBrush></Border><Border x:Name="h" CornerRadius="22" Background="White" Opacity="0"/><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Grid>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="h" Property="Opacity" Value=".12"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="h" Property="Opacity" Value=".22"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="2"/><Setter TargetName="b" Property="BorderBrush" Value="White"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid x:Name="Root" Opacity="0" RenderTransformOrigin=".5,.5"><Grid.RenderTransform><ScaleTransform x:Name="Pop" ScaleX=".94" ScaleY=".94"/></Grid.RenderTransform>
  <Border Margin="44" CornerRadius="32" BorderThickness="9" BorderBrush="{StaticResource Siri}" Opacity=".95"><Border.Effect><BlurEffect Radius="34"/></Border.Effect></Border>
  <Grid Margin="44" x:Name="Card">
   <Rectangle x:Name="Back" RadiusX="32" RadiusY="32"/>
   <Rectangle RadiusX="32" RadiusY="32" Fill="#A8141620"/>
   <Rectangle RadiusX="32" RadiusY="32"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint=".35,1"><GradientStop Color="#40FFFFFF" Offset="0"/><GradientStop Color="#0AFFFFFF" Offset=".38"/><GradientStop Color="#00FFFFFF" Offset=".7"/><GradientStop Color="#1FFFFFFF" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
   <Rectangle RadiusX="32" RadiusY="32" Stroke="{StaticResource Siri}" StrokeThickness="2.5"/>
   <Rectangle RadiusX="30" RadiusY="30" Margin="2" StrokeThickness="1.2"><Rectangle.Stroke><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#E6FFFFFF" Offset="0"/><GradientStop Color="#1AFFFFFF" Offset=".35"/><GradientStop Color="#0DFFFFFF" Offset=".65"/><GradientStop Color="#A6FFFFFF" Offset="1"/></LinearGradientBrush></Rectangle.Stroke></Rectangle>
   <Grid Margin="28,24,28,22"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock x:Name="Ask" Foreground="White" FontSize="20" FontWeight="SemiBold" TextAlignment="Center"/>
    <TextBlock x:Name="What" Grid.Row="1" Foreground="#E0FFFFFF" FontSize="14" TextAlignment="Center" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" VerticalAlignment="Center" MaxHeight="42" Margin="0,4"/>
    <Grid Grid.Row="2"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="12"/><ColumnDefinition/></Grid.ColumnDefinitions><Button x:Name="No"/><Button x:Name="Yes" Grid.Column="2" Background="#E62F6BFF"/></Grid>
    <TextBlock x:Name="Left" Grid.Row="3" Foreground="#B3FFFFFF" FontSize="12" TextAlignment="Center" Margin="0,9,0,0"/>
   </Grid></Grid></Grid></Window>
'@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$e = @{}; foreach ($n in 'Root', 'Pop', 'Card', 'Back', 'Ask', 'What', 'No', 'Yes', 'Left') { $e[$n] = $w.FindName($n) }
$e.Ask.Text = $t[$Kind]; $e.What.Text = $detail; $e.No.Content = $t.no; $e.Yes.Content = $t.yes
$script:answer = 'deny'; $script:shown = $null
$e.No.Add_Click({ $w.Close() })
$e.Yes.Add_Click({ if ($script:shown -and ((Get-Date) - $script:shown).TotalMilliseconds -gt 600) { $script:answer = 'allow'; $w.Close() } })   # ignores a click already on its way when the question appeared
$w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.Close() } })
$w.Add_SourceInitialized({
  $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle
  [void][A]::SetWindowLong($h, -20, ([A]::GetWindowLong($h, -20) -bor 0x80))
  # Over CapCut if it is on screen, otherwise in the middle of the main screen.
  $r = New-Object A+R; $area = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $cx = $area.X + $area.Width / 2; $cy = $area.Y + $area.Height / 2
  $cap = Get-Process -Name CapCut -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and -not [A]::IsIconic($_.MainWindowHandle) } | Select-Object -First 1
  if ($cap -and [A]::GetWindowRect($cap.MainWindowHandle, [ref]$r) -and $r.Rt - $r.L -gt 400) { $cx = ($r.L + $r.Rt) / 2; $cy = ($r.T + $r.B) / 2 }
  [void][A]::SetWindowPos($h, [IntPtr]::Zero, [int]($cx - 50), [int]($cy - 50), 0, 0, 0x15)
  $m = [Windows.PresentationSource]::FromVisual($w).CompositionTarget.TransformToDevice; $pw = [int]($w.Width * $m.M11); $ph = [int]($w.Height * $m.M22); $px = [int]($cx - $pw / 2); $py = [int]($cy - $ph / 2)
  # The glass: what is behind the card, softened. It stays in memory only.
  try {
    $in = [int](44 * $m.M11); $b = New-Object Drawing.Bitmap ($pw - 2 * $in), ($ph - 2 * $in); $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($px + $in, $py + $in, 0, 0, $b.Size); $g.Dispose()
    $tiny = New-Object Drawing.Bitmap $b, ([Math]::Max(1, [int]($b.Width / 14))), ([Math]::Max(1, [int]($b.Height / 14))); $ms = New-Object IO.MemoryStream; $tiny.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $ms.Position = 0
    $bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.StreamSource = $ms; $bi.EndInit(); $br = New-Object Windows.Media.ImageBrush $bi; $br.Stretch = 'Fill'; $br.Viewbox = New-Object Windows.Rect 0.04, 0.04, 0.92, 0.92; [Windows.Media.RenderOptions]::SetBitmapScalingMode($e.Back, 'HighQuality'); $e.Back.Fill = $br; $b.Dispose(); $tiny.Dispose()
  } catch { $e.Back.Fill = [Windows.Media.Brushes]::Black }
  [void][A]::SetWindowPos($h, [IntPtr](-1), $px, $py, $pw, $ph, 0x10)
})
$w.Add_ContentRendered({
  $script:shown = Get-Date
  $fast = New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(260)); $ease = New-Object Windows.Media.Animation.CubicEase
  $e.Root.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation 0, 1, $fast))
  foreach ($p in [Windows.Media.ScaleTransform]::ScaleXProperty, [Windows.Media.ScaleTransform]::ScaleYProperty) { $a = New-Object Windows.Media.Animation.DoubleAnimation 0.94, 1, $fast; $a.EasingFunction = $ease; $e.Pop.BeginAnimation($p, $a) }
  if ([Windows.SystemParameters]::ClientAreaAnimation) { $spin = New-Object Windows.Media.Animation.DoubleAnimation 0, 360, (New-Object Windows.Duration ([TimeSpan]::FromSeconds(7))); $spin.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $w.Resources['Siri'].RelativeTransform.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $spin) }
})
$end = (Get-Date).AddSeconds($Seconds); $tick = New-Object Windows.Threading.DispatcherTimer; $tick.Interval = [TimeSpan]::FromMilliseconds(250)
$show = { $s = [Math]::Ceiling(($end - (Get-Date)).TotalSeconds); if ($s -le 0) { $script:answer = 'timeout'; $w.Close() } else { $e.Left.Text = "$s $($t.wait)" } }
$tick.Add_Tick($show); & $show; $tick.Start()
[void]$w.ShowDialog(); $tick.Stop()
Write-Output $script:answer
