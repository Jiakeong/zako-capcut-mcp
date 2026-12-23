# Sees and controls CapCut's own windows only. Works in the background: the real mouse and keyboard are not used.
param([string]$Action, [int]$X = 0, [int]$Y = 0, [string]$Key = '', [int]$MaxWidth = 1400, [string]$Out = '', [string]$Beat = '', [string]$Crop = '', [int]$At = -1, [int]$AtY = -1)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Drawing;
public static class W {
  public delegate bool P(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [StructLayout(LayoutKind.Sequential)] public struct Pt { public int X, Y; }
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] static extern bool ScreenToClient(IntPtr h, ref Pt p);
  [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }
  public static List<long> Find(HashSet<uint> pids, bool min) { var o = new List<long>(); EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); R r; if (pids.Contains(p) && IsWindowVisible(h) && IsIconic(h) == min && GetWindowRect(h, out r) && (min || (r.Rt - r.L > 150 && r.B - r.T > 80))) o.Add(h.ToInt64()); return true; }, IntPtr.Zero); return o; }
  public static Bitmap Shot(IntPtr h) { R r; GetWindowRect(h, out r); var b = new Bitmap(r.Rt - r.L, r.B - r.T); using (var g = Graphics.FromImage(b)) { var dc = g.GetHdc(); PrintWindow(h, dc, 2); g.ReleaseHdc(dc); } return b; }
  static IntPtr Lp(int x, int y) { return new IntPtr((y << 16) | (x & 0xFFFF)); }
  static Pt Client(IntPtr h, int x, int y) { R r; GetWindowRect(h, out r); var p = new Pt { X = r.L + x, Y = r.T + y }; ScreenToClient(h, ref p); return p; }
  public static void Click(IntPtr h, int x, int y) { var p = Client(h, x, y); var l = Lp(p.X, p.Y); PostMessage(h, 0x200, IntPtr.Zero, l); PostMessage(h, 0x201, new IntPtr(1), l); System.Threading.Thread.Sleep(60); PostMessage(h, 0x202, IntPtr.Zero, l); }
  public static void Wheel(IntPtr h, int x, int y, int n) { R r; GetWindowRect(h, out r); for (int i = 0; i < Math.Abs(n); i++) { PostMessage(h, 0x20A, new IntPtr((n > 0 ? 120 : -120) << 16), Lp(r.L + x, r.T + y)); System.Threading.Thread.Sleep(40); } }
  public static void Key(IntPtr h, int k) { PostMessage(h, 0x100, new IntPtr(k), new IntPtr(1)); System.Threading.Thread.Sleep(40); PostMessage(h, 0x101, new IntPtr(k), new IntPtr(unchecked((int)0xC0000001))); }
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  // CapCut ignores keys while it thinks it is in the background; this tells it otherwise without taking the user's focus.
  public static void Wake(IntPtr h) { PostMessage(h, 0x86, new IntPtr(1), IntPtr.Zero); PostMessage(h, 0x6, new IntPtr(1), IntPtr.Zero); PostMessage(h, 0x7, IntPtr.Zero, IntPtr.Zero); System.Threading.Thread.Sleep(150); }
  public static void Restore(IntPtr h) { ShowWindow(h, 4); }
  public static void Close(IntPtr h) { PostMessage(h, 0x10, IntPtr.Zero, IntPtr.Zero); }
}
'@
[W]::Dpi()
function Reply($o) { $o | ConvertTo-Json -Depth 6 -Compress; exit 0 }
$apps = Join-Path $env:LOCALAPPDATA 'CapCut\Apps\'
$pids = New-Object 'System.Collections.Generic.HashSet[uint32]'
Get-Process -Name CapCut -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($apps, 'OrdinalIgnoreCase') } | ForEach-Object { [void]$pids.Add([uint32]$_.Id) }
$wins = @(if ($pids.Count) { [W]::Find($pids, $false) })
if (-not $wins.Count -and $Action -in 'close', 'restore') { $wins = @(if ($pids.Count) { [W]::Find($pids, $true) }) }
if (-not $wins.Count) { Reply @{ error = 'No CapCut window is open (or it is minimised: ask the user to restore it).' } }
# The largest window is the home screen or the editor; smaller ones are pop-ups.
$main = $wins | Sort-Object { $r = New-Object W+R; [void][W]::GetWindowRect([IntPtr]$_, [ref]$r); -(($r.Rt - $r.L) * ($r.B - $r.T)) } | Select-Object -First 1
$h = [IntPtr]$main; $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r)
$w = $r.Rt - $r.L; $scale = [Math]::Min(1.0, $MaxWidth / $w)
$px = [int]($X / $scale); $py = [int]($Y / $scale)
# Lets Claude's pointer glide to the spot before the action happens there. Decoration only.
function Show-Pointer([int]$cx, [int]$cy, [string]$kind) { if ($Beat) { try { [IO.File]::WriteAllText("$Beat.cur", "$cx $cy $kind $([Guid]::NewGuid().ToString('N'))"); Start-Sleep -Milliseconds 700 } catch { } } }
switch ($Action) {
  'restore' { [W]::Restore($h); Reply @{ ok = $true } }
  'close' { [W]::Close($h); Reply @{ ok = $true } }
  'click' { Show-Pointer $px $py 'click'; [W]::Click($h, $px, $py); Reply @{ ok = $true } }
  'scroll' { $sx = [int]($w * 0.55); $sy = [int](($r.B - $r.T) * 0.6); if ($At -ge 0) { $sx = [int]($At / $scale); $sy = [int]($AtY / $scale) }; Show-Pointer $sx $sy 'scroll'; [W]::Wheel($h, $sx, $sy, $Y); Reply @{ ok = $true } }
  'key' { [W]::Wake($h); for ($i = 0; $i -lt [Math]::Max(1, $Y); $i++) { [W]::Key($h, [int]$Key); Start-Sleep -Milliseconds 30 }; Reply @{ ok = $true } }
  'look' {
    $b = [W]::Shot($h); $iw = [int]($w * $scale); $ih = [int]($b.Height * $scale)
    $s = New-Object Drawing.Bitmap $iw, $ih; $g = [Drawing.Graphics]::FromImage($s); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($b, 0, 0, $iw, $ih); $g.Dispose()
    if ($Crop) { $k = $Crop.Split('_') | ForEach-Object { [int]$_ }; $c = $s.Clone((New-Object Drawing.Rectangle $k[0], $k[1], $k[2], $k[3]), $s.PixelFormat); $s.Dispose(); $s = $c }
    $s.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $s.Dispose()
    $full = "$Out.full.png"; $b.Save($full, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    [void][Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]; [void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]; [void][Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]; [void][Windows.Globalization.Language, Windows.Foundation, ContentType = WindowsRuntime]
    $as = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    function Await($t, $type) { $k = $as.MakeGenericMethod($type).Invoke($null, @($t)); $k.Wait(); $k.Result }
    $f = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($full)) ([Windows.Storage.StorageFile])
    $st = Await ($f.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    $d = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($st)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $sb = Await ($d.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $lines = @()
    foreach ($tag in 'en-US', 'zh-Hans-CN') {
      $lang = New-Object Windows.Globalization.Language $tag
      if (-not [Windows.Media.Ocr.OcrEngine]::IsLanguageSupported($lang)) { continue }
      $res = Await ([Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage($lang).RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])
      foreach ($ln in $res.Lines) { $q = $ln.Words | ForEach-Object { $_.BoundingRect }
        $l = ($q | ForEach-Object { $_.X } | Measure-Object -Minimum).Minimum; $t = ($q | ForEach-Object { $_.Y } | Measure-Object -Minimum).Minimum; $rt = ($q | ForEach-Object { $_.X + $_.Width } | Measure-Object -Maximum).Maximum; $bt = ($q | ForEach-Object { $_.Y + $_.Height } | Measure-Object -Maximum).Maximum
        $lines += @{ lang = $tag; text = $ln.Text; box = @([int]($l * $scale), [int]($t * $scale), [int]($rt * $scale), [int]($bt * $scale)) } }
    }
    $st.Dispose(); Remove-Item $full -Confirm:$false
    Reply @{ width = $iw; height = $ih; left = $r.L; top = $r.T; pixels = @($w, ($r.B - $r.T)); windows = $wins.Count; lines = $lines }
  }
}
Reply @{ error = 'Unknown action' }
