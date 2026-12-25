# Sees and controls CapCut's own windows only. Works in the background: the real mouse and keyboard are not used.
param([string]$Action, [int]$X = 0, [int]$Y = 0, [string]$Key = '', [int]$MaxWidth = 1400, [string]$Out = '', [string]$Beat = '', [string]$Crop = '', [int]$At = -1, [int]$AtY = -1, [string]$Btn = 'left', [string]$Text64 = '', [string]$Enter = '', [switch]$Soon)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Drawing;
// Windows' own virtual-desktop manager (public, documented). Lets Zako read which desktop CapCut sits on and put it back there, so opening a project does not drag CapCut onto the desktop the user is looking at.
[ComImport, Guid("a5cd92ff-29be-454c-8d04-d82879fb3f1b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IVirtualDesktopManager {
  [PreserveSig] int IsWindowOnCurrentVirtualDesktop(IntPtr h, out int on);
  [PreserveSig] int GetWindowDesktopId(IntPtr h, out Guid id);
  [PreserveSig] int MoveWindowToDesktop(IntPtr h, ref Guid id);
}
public static class W {
  public delegate bool P(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [StructLayout(LayoutKind.Sequential)] public struct Pt { public int X, Y; }
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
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
  public static void Click2(IntPtr h, int x, int y, bool right) { var p = Client(h, x, y); var l = Lp(p.X, p.Y); uint d = right ? 0x204u : 0x203u; PostMessage(h, 0x200, IntPtr.Zero, l); PostMessage(h, d, new IntPtr(right ? 2 : 1), l); System.Threading.Thread.Sleep(60); PostMessage(h, right ? 0x205u : 0x202u, IntPtr.Zero, l); }
  public static void Click(IntPtr h, int x, int y) { var p = Client(h, x, y); var l = Lp(p.X, p.Y); PostMessage(h, 0x200, IntPtr.Zero, l); PostMessage(h, 0x201, new IntPtr(1), l); System.Threading.Thread.Sleep(60); PostMessage(h, 0x202, IntPtr.Zero, l); }
  // Hover only: some CapCut controls (a card's "+") appear only while the pointer rests on them. A short dwell of mouse-move messages reveals them without clicking.
  public static void Move(IntPtr h, int x, int y) { var p = Client(h, x, y); var l = Lp(p.X, p.Y); for (int i = 0; i < 3; i++) { PostMessage(h, 0x200, IntPtr.Zero, l); System.Threading.Thread.Sleep(120); } }
  public static void Drag(IntPtr h, int x1, int y1, int x2, int y2) { var a = Client(h, x1, y1); var b = Client(h, x2, y2); PostMessage(h, 0x200, IntPtr.Zero, Lp(a.X, a.Y)); System.Threading.Thread.Sleep(80); PostMessage(h, 0x201, new IntPtr(1), Lp(a.X, a.Y)); System.Threading.Thread.Sleep(180); int n = 14; for (int i = 1; i <= n; i++) { int x = a.X + (b.X - a.X) * i / n, y = a.Y + (b.Y - a.Y) * i / n; PostMessage(h, 0x200, new IntPtr(1), Lp(x, y)); System.Threading.Thread.Sleep(45); } System.Threading.Thread.Sleep(150); PostMessage(h, 0x200, new IntPtr(1), Lp(b.X, b.Y)); System.Threading.Thread.Sleep(80); PostMessage(h, 0x202, IntPtr.Zero, Lp(b.X, b.Y)); }
  public static void Wheel(IntPtr h, int x, int y, int n) { R r; GetWindowRect(h, out r); for (int i = 0; i < Math.Abs(n); i++) { PostMessage(h, 0x20A, new IntPtr((n > 0 ? 120 : -120) << 16), Lp(r.L + x, r.T + y)); System.Threading.Thread.Sleep(40); } }
  public static void Key(IntPtr h, int k) { bool now = Front(h); if (front && !now) Wake(h); front = now; PostMessage(h, 0x100, new IntPtr(k), new IntPtr(1)); System.Threading.Thread.Sleep(40); PostMessage(h, 0x101, new IntPtr(k), new IntPtr(unchecked((int)0xC0000001))); }
  public static void Type(IntPtr h, string s) { foreach (char c in s) { PostMessage(h, 0x102, new IntPtr(c), new IntPtr(1)); System.Threading.Thread.Sleep(15); } }
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  // CapCut ignores keys while it thinks it is in the background; this tells it otherwise without taking the user's focus.
  // After the user has clicked another window, CapCut ignores the first of these and accepts the second.
  static bool front;
  public static void Wake(IntPtr h) { front = Front(h); for (int i = 0; i < 2; i++) { PostMessage(h, 0x86, new IntPtr(1), IntPtr.Zero); PostMessage(h, 0x6, new IntPtr(1), IntPtr.Zero); PostMessage(h, 0x7, IntPtr.Zero, IntPtr.Zero); System.Threading.Thread.Sleep(150); } }
  public static void Restore(IntPtr h) { ShowWindow(h, 4); }
  [StructLayout(LayoutKind.Sequential)] struct Wp { public int Len, Flags, Show, MinX, MinY, MaxX, MaxY; public R N; }
  [DllImport("user32.dll")] static extern bool GetWindowPlacement(IntPtr h, ref Wp p);
  [DllImport("user32.dll")] static extern bool SetWindowPlacement(IntPtr h, ref Wp p);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] static extern bool GetLayeredWindowAttributes(IntPtr h, out uint k, out byte a, out uint f);
  [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint k, byte a, uint f);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  const int Layered = 0x80000, Through = 0x20;
  // A minimised window draws nothing and has no buttons. Quiet() opens it fully transparent, behind everything and without
  // focus, so it can be read and clicked while the user still sees it as minimised. Hush() puts it back as it was.
  static Wp was; static int style; static uint key, how; static byte alpha; static bool had, hidden;
  // CapCut's small helper windows come back together with their main window, so they are made transparent too.
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
  class Extra { public IntPtr H; public int Style; public uint Key, How; public byte Alpha; public bool Had; }
  static readonly List<Extra> extras = new List<Extra>();
  static List<IntPtr> Owned(IntPtr h) { var o = new List<IntPtr>(); EnumWindows((w, l) => { if (GetWindow(w, 4) == h) o.Add(w); return true; }, IntPtr.Zero); return o; }
  static void Veil(IntPtr h) { foreach (var w in Owned(h)) { var e = new Extra { H = w, Style = GetWindowLong(w, -20) }; e.Had = GetLayeredWindowAttributes(w, out e.Key, out e.Alpha, out e.How); if (!e.Had && (e.Style & Layered) != 0) continue; extras.Add(e); SetWindowLong(w, -20, e.Style | Layered | Through); SetLayeredWindowAttributes(w, 0, 0, 2); } }
  static void Unveil() { foreach (var e in extras) { if (e.Had) SetLayeredWindowAttributes(e.H, e.Key, e.Alpha, e.How); else SetLayeredWindowAttributes(e.H, 0, 255, 2); SetWindowLong(e.H, -20, e.Style); } extras.Clear(); }
  // CapCut sometimes pulls itself to the front when it is woken. That is not the user's doing: the focus goes back.
  [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "GetClassNameW")] static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  static bool Front(IntPtr h) { return Same(GetForegroundWindow(), h); }
  static bool Same(IntPtr f, IntPtr h) { uint a, b; if (f == IntPtr.Zero) return false; GetWindowThreadProcessId(f, out a); GetWindowThreadProcessId(h, out b); return a == b; }
  static IntPtr before; static bool ours; static volatile bool chosen, over;
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int n);
  static IntPtr Under(IntPtr h) {
    uint mine, p; GetWindowThreadProcessId(h, out mine); var found = IntPtr.Zero;
    EnumWindows((w, l) => { int gone; R r; GetWindowThreadProcessId(w, out p); int x = GetWindowLong(w, -20);
      if (p == mine || !IsWindowVisible(w) || IsIconic(w) || (x & 0x08000088) != 0 || GetWindow(w, 4) != IntPtr.Zero) return true;
      if (DwmGetWindowAttribute(w, 14, out gone, 4) == 0 && gone != 0) return true;
      GetWindowRect(w, out r); if (r.Rt - r.L < 200 || r.B - r.T < 100) return true;
      found = w; return false; }, IntPtr.Zero);
    return found;
  }
  // The taskbar, Alt+Tab or the Start menu. Coming to CapCut from there is the user's own choice; typing in another app is not.
  static bool Switcher(IntPtr w) {
    var s = new System.Text.StringBuilder(80); GetClassName(w, s, 80); var c = s.ToString();
    return c == "Shell_TrayWnd" || c == "Shell_SecondaryTrayWnd" || c == "XamlExplorerHostIslandWindow" || c == "MultitaskingViewFrame" || c == "TaskListThumbnailWnd" || c == "Windows.UI.Core.CoreWindow";
  }
  // Follows the app the user is in, all the time CapCut is awake: they may switch at any moment.
  static void Follow(IntPtr h) {
    var last = GetForegroundWindow(); bool picking = false; // only a switch made from now on counts
    while (!over) {
      var f = GetForegroundWindow();
      if (f != last && f != IntPtr.Zero) { if (Same(f, h)) { if (picking) chosen = true; } else { picking = Switcher(f); if (!picking) before = f; } last = f; }
      System.Threading.Thread.Sleep(5);
    }
  }
  static void GiveBack(IntPtr h) {
    if (before == IntPtr.Zero || ours || chosen) return;
    var f = GetForegroundWindow(); if (!Same(f, h)) return; // the user has just gone elsewhere
    SetForegroundWindow(before); if (GetForegroundWindow() != f) return;
    // Windows refuses this from a background program while the user is busy. Sharing the input of both apps for a moment makes it allowed.
    uint p, t = GetWindowThreadProcessId(f, out p), u = GetWindowThreadProcessId(before, out p), me = GetCurrentThreadId();
    bool one = AttachThreadInput(me, t, true), two = u != t && AttachThreadInput(me, u, true);
    try { SetForegroundWindow(before); } finally { if (two) AttachThreadInput(me, u, false); if (one) AttachThreadInput(me, t, false); }
  }
  public static void Quiet(IntPtr h) {
    before = GetForegroundWindow(); ours = Front(h); chosen = over = false;
    // The focus is stuck on CapCut although it is minimised: nobody is using it, so it belongs to the user's top window.
    if (ours && IsIconic(before)) { before = Under(h); ours = before == IntPtr.Zero; }
    var eye = new System.Threading.Thread(() => Follow(h)); eye.IsBackground = true; eye.Start();
    Veil(h);
    was = new Wp { Len = 44 }; GetWindowPlacement(h, ref was); style = GetWindowLong(h, -20);
    had = GetLayeredWindowAttributes(h, out key, out alpha, out how); hidden = had || (style & Layered) == 0;
    if (hidden) { SetWindowLong(h, -20, style | Layered | Through); SetLayeredWindowAttributes(h, 0, 0, 2); }
    ShowWindow(h, 4); SetWindowPos(h, new IntPtr(1), 0, 0, 0, 0, 0x13);
    // Coming to the front right after waking is CapCut's own doing, even if the user is typing in another app at that moment.
    for (int i = 0; i < 35; i++) { if (!ours && Front(h)) GiveBack(h); System.Threading.Thread.Sleep(10); }
  }
  public static void Hush(IntPtr h) {
    // The user may have opened CapCut themselves meanwhile: then it stays open.
    bool front = Front(h), user = !ours && chosen;
    if (!user && !IsIconic(h)) { ShowWindow(h, front ? 6 : 7); if (front) GiveBack(h); if ((was.Flags & 2) != 0) { was.Show = 7; SetWindowPlacement(h, ref was); } 
      // CapCut can also take the focus while it is being minimised.
      for (int i = 0; i < 30; i++) { if (IsIconic(h) && Front(h)) GiveBack(h); System.Threading.Thread.Sleep(10); }
    }
    over = true;
    Unveil(); if (!hidden) return;
    if (had) SetLayeredWindowAttributes(h, key, alpha == 0 ? (byte)255 : alpha, how); else SetLayeredWindowAttributes(h, 0, 255, 2);
    SetWindowLong(h, -20, style);
  }
  // If an earlier run was cut off, a window could still be transparent: make it visible again.
  public static void Heal(IntPtr h) { uint k, f; byte a; foreach (var w in Owned(h)) if ((GetWindowLong(w, -20) & Through) != 0 && GetLayeredWindowAttributes(w, out k, out a, out f) && a == 0) { SetLayeredWindowAttributes(w, k, 255, f); SetWindowLong(w, -20, GetWindowLong(w, -20) & ~Through); }
    if (GetLayeredWindowAttributes(h, out k, out a, out f) && (f & 2) != 0 && a == 0) { SetLayeredWindowAttributes(h, k, 255, f); SetWindowLong(h, -20, GetWindowLong(h, -20) & ~Through); } }
  public static void Minimise(IntPtr h) { ShowWindow(h, GetForegroundWindow() == h ? 6 : 7); }
  // With a project open, CapCut has two windows. Only the home screen is marked as an app window (WS_EX_APPWINDOW).
  public static bool IsHome(IntPtr h) { return (GetWindowLong(h, -20) & 0x40000) != 0; }
  public static void Close(IntPtr h) { PostMessage(h, 0x10, IntPtr.Zero, IntPtr.Zero); }
  static IVirtualDesktopManager vdm;
  static IVirtualDesktopManager Vdm() { if (vdm == null) { var t = System.Type.GetTypeFromCLSID(new Guid("aa509086-5ca9-4c25-8f95-589d3c07b48a")); vdm = (IVirtualDesktopManager)Activator.CreateInstance(t); } return vdm; }
  public static string Desk(IntPtr h) { Guid g; return Vdm().GetWindowDesktopId(h, out g) == 0 ? g.ToString() : ""; }
  public static bool OnCurrent(IntPtr h) { int on; return Vdm().IsWindowOnCurrentVirtualDesktop(h, out on) == 0 ? on != 0 : true; }
  public static bool MoveDesk(IntPtr h, string id) { Guid g = new Guid(id); return Vdm().MoveWindowToDesktop(h, ref g) == 0; }
}
'@
[W]::Dpi()
$script:quiet = $false
function Reply($o) { if ($script:quiet) { $script:quiet = $false; if ($Action -in 'click', 'key', 'scroll', 'type') { Start-Sleep -Milliseconds 450 }; [W]::Hush($h); $o.minimised = [W]::IsIconic($h) }; $o | ConvertTo-Json -Depth 6 -Compress; exit 0 }
$turn = New-Object Threading.Mutex $false, 'Local\ZakoCapcutWindow'
try { $mine = $turn.WaitOne(20000) } catch [Threading.AbandonedMutexException] { $mine = $true }
if (-not $mine) { Reply @{ error = 'Another agent is using the CapCut window. Try again in a moment.' } }
$apps = Join-Path $env:LOCALAPPDATA 'CapCut\Apps\'
$pids = New-Object 'System.Collections.Generic.HashSet[uint32]'
Get-Process -Name CapCut -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($apps, 'OrdinalIgnoreCase') } | ForEach-Object { [void]$pids.Add([uint32]$_.Id) }
if ($Action -eq 'health') {
  if (-not $pids.Count) { Reply @{ running = $false } }
  $all = @(Get-Process -Id @($pids) -ErrorAction SilentlyContinue); $one = $all | Sort-Object WorkingSet64 -Descending | Select-Object -First 1; $t0 = ($all | Measure-Object -Property CPU -Sum).Sum; Start-Sleep -Milliseconds 1000
  $all = @(Get-Process -Id @($pids) -ErrorAction SilentlyContinue); $t1 = ($all | Measure-Object -Property CPU -Sum).Sum; $os = Get-CimInstance Win32_OperatingSystem; $disk = New-Object IO.DriveInfo ($env:LOCALAPPDATA.Substring(0, 1))
  Reply @{ running = $true; answers = [bool]$one.Responding; memory_mb = [int](($all | Measure-Object -Property WorkingSet64 -Sum).Sum / 1MB); cpu_percent = [int][Math]::Max(0.0, 100.0 * ($t1 - $t0) / [Environment]::ProcessorCount); free_memory_mb = [int]($os.FreePhysicalMemory / 1KB); free_disk_gb = [int]($disk.AvailableFreeSpace / 1GB) }
}
$wins = @(if ($pids.Count) { [W]::Find($pids, $false) })
$min = @(if ($pids.Count) { [W]::Find($pids, $true) }); $editor = @($min | Where-Object { -not [W]::IsHome([IntPtr]$_) })
$asleep = -not $wins.Count -or ($editor.Count -and -not @($wins | Where-Object { -not [W]::IsHome([IntPtr]$_) }).Count)
if ($asleep) { $wins = @(if ($editor.Count) { $editor } else { $min }) }
if (-not $wins.Count) { Reply @{ error = 'No CapCut window is open.' } }
$wins | ForEach-Object { [W]::Heal([IntPtr]$_) }
if ($Action -eq 'heal') { Reply @{ ok = $true } }
if ($asleep -and $Action -eq 'click' -and $Btn -eq 'right') { Reply @{ error = 'CapCut is minimised, and a right-click menu closes when it goes back to being minimised. Ask the user to open the CapCut window for this one.' } }
$main = $wins | Sort-Object { $r = New-Object W+R; [void][W]::GetWindowRect([IntPtr]$_, [ref]$r); -(($r.Rt - $r.L) * ($r.B - $r.T)) } | Select-Object -First 1
$h = [IntPtr]$main
trap { if ($script:quiet) { $script:quiet = $false; [W]::Hush($h) }; break }
if ($asleep -and $Action -in 'click', 'scroll', 'key', 'look', 'type') { $script:quiet = $true; [W]::Quiet($h) }
$r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r)
$w = $r.Rt - $r.L; $scale = [Math]::Min(1.0, $MaxWidth / $w)
$px = [int]($X / $scale); $py = [int]($Y / $scale)
# Lets Claude's pointer glide to the spot before the action happens there. Decoration only.
function Show-Pointer([int]$cx, [int]$cy, [string]$kind) { if ($Beat -and -not $script:quiet) { try { [IO.File]::WriteAllText("$Beat.cur", "$cx $cy $kind $([Guid]::NewGuid().ToString('N'))"); Start-Sleep -Milliseconds 700 } catch { } } }
switch ($Action) {
  'restore' { [W]::Restore($h); Reply @{ ok = $true } }
  'minimise' { [W]::Minimise($h); Reply @{ ok = $true } }
  'close' { [W]::Close($h); Reply @{ ok = $true } }
  'click' { Show-Pointer $px $py 'click'; if ($Btn -ne 'right') { [W]::Click($h, $px, $py) }; if ($Btn -ne 'left') { [W]::Click2($h, $px, $py, $Btn -eq 'right') }; Reply @{ ok = $true } }
  'move' { Show-Pointer $px $py 'click'; [W]::Move($h, $px, $py); Reply @{ ok = $true } }
  'drag' { $tx = [int]($At / $scale); $ty = [int]($AtY / $scale); Show-Pointer $px $py 'click'; [W]::Drag($h, $px, $py, $tx, $ty); Reply @{ ok = $true } }
  'desktop' { $desk = ''; $cur = $true; $moved = $false; $okc = $true; try { if ($Key) { $moved = [W]::MoveDesk($h, $Key) } else { $desk = [W]::Desk($h); $cur = [W]::OnCurrent($h) } } catch { $okc = $false }; Reply @{ ok = $okc; desktop = $desk; on_current = $cur; moved = $moved } }
  'scroll' { $sx = [int]($w * 0.55); $sy = [int](($r.B - $r.T) * 0.6); if ($At -ge 0) { $sx = [int]($At / $scale); $sy = [int]($AtY / $scale) }; Show-Pointer $sx $sy 'scroll'; [W]::Wheel($h, $sx, $sy, $Y); Reply @{ ok = $true } }
  'key' { [W]::Wake($h); for ($i = 0; $i -lt [Math]::Max(1, $Y); $i++) { [W]::Key($h, [int]$Key); Start-Sleep -Milliseconds 30 }; Reply @{ ok = $true } }
  'closepop' { $n = 0; foreach ($one in $wins) { if ($one -ne $main -and -not [W]::IsHome([IntPtr]$one)) { [W]::Close([IntPtr]$one); $n++ } }; Reply @{ ok = $true; closed = $n } }
  'type' { [W]::Wake($h); [W]::Type($h, [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Text64))); if ($Enter) { Start-Sleep -Milliseconds 80; [W]::Key($h, 13) }; Reply @{ ok = $true } }
  'tree' {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $clock = [Diagnostics.Stopwatch]::StartNew(); $walk = [Windows.Automation.TreeWalker]::ControlViewWalker; $queue = New-Object Collections.Queue; $queue.Enqueue([Windows.Automation.AutomationElement]::FromHandle($h)); $found = @(); $count = 0
    while ($queue.Count -and $clock.ElapsedMilliseconds -lt 6000 -and $found.Count -lt 300) {
      $e = $queue.Dequeue(); $count++
      try { $q = $e.Current; $b = $q.BoundingRectangle; if ($q.Name -and -not $b.IsEmpty -and -not $q.IsOffscreen) { $v = ''; $p = $null; if ($e.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern, [ref]$p)) { $v = [string]$p.Current.Value }; $found += @{ name = $q.Name; kind = ($q.ControlType.ProgrammaticName -replace '^ControlType\.'); value = $v; on = $q.IsEnabled; box = @([int](($b.Left - $r.L) * $scale), [int](($b.Top - $r.T) * $scale), [int](($b.Right - $r.L) * $scale), [int](($b.Bottom - $r.T) * $scale)) } }; $c = $walk.GetFirstChild($e); while ($c) { $queue.Enqueue($c); $c = $walk.GetNextSibling($c) } } catch { }
    }
    Reply @{ elements = @($found); seen = $count }
  }
  'look' {
    $b = [W]::Shot($h); $iw = [int]($w * $scale); $ih = [int]($b.Height * $scale)
    $s = New-Object Drawing.Bitmap $iw, $ih; $g = [Drawing.Graphics]::FromImage($s); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($b, 0, 0, $iw, $ih); $g.Dispose()
    if ($Crop) { $k = $Crop.Split('_') | ForEach-Object { [int]$_ }; $c = $s.Clone((New-Object Drawing.Rectangle $k[0], $k[1], $k[2], $k[3]), $s.PixelFormat); $s.Dispose(); $s = $c }
    $s.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $s.Dispose()
    if ($Soon -and -not $script:quiet) { [Console]::Out.WriteLine((@{ soon = $true; width = $iw; height = $ih; left = $r.L; top = $r.T; pixels = @($w, ($r.B - $r.T)) } | ConvertTo-Json -Compress)); [Console]::Out.Flush() }
    $full = "$Out.full.png"; $b.Save($full, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    [void][Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]; [void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]; [void][Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]; [void][Windows.Globalization.Language, Windows.Foundation, ContentType = WindowsRuntime]
    $as = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    function Await($t, $type) { $k = $as.MakeGenericMethod($type).Invoke($null, @($t)); $k.Wait(); $k.Result }
    function Open-Picture($path) {
      $f = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
      $script:st = Await ($f.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
      $d = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($script:st)) ([Windows.Graphics.Imaging.BitmapDecoder])
      Await ($d.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    }
    $sb = Open-Picture $full
    $lines = @()
    foreach ($tag in 'en-US', 'zh-Hans-CN') {
      $lang = New-Object Windows.Globalization.Language $tag
      if (-not [Windows.Media.Ocr.OcrEngine]::IsLanguageSupported($lang)) { continue }
      $res = Await ([Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage($lang).RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])
      foreach ($ln in $res.Lines) {
        $groups = @(); $cur = @()
        foreach ($wd in $ln.Words) { if ($cur.Count) { $e = $cur[-1].BoundingRect; if ($wd.BoundingRect.X - ($e.X + $e.Width) -gt 1.5 * [Math]::Max($e.Height, $wd.BoundingRect.Height)) { $groups += ,$cur; $cur = @() } }; $cur += $wd }
        if ($cur.Count) { $groups += ,$cur }
        foreach ($gr in $groups) { $q = $gr | ForEach-Object { $_.BoundingRect }
        $l = ($q | ForEach-Object { $_.X } | Measure-Object -Minimum).Minimum; $t = ($q | ForEach-Object { $_.Y } | Measure-Object -Minimum).Minimum; $rt = ($q | ForEach-Object { $_.X + $_.Width } | Measure-Object -Maximum).Maximum; $bt = ($q | ForEach-Object { $_.Y + $_.Height } | Measure-Object -Maximum).Maximum
        $lines += @{ lang = $tag; text = $(if ($groups.Count -gt 1) { ($gr | ForEach-Object { $_.Text }) -join ' ' } else { $ln.Text }); box = @([int]($l * $scale), [int]($t * $scale), [int]($rt * $scale), [int]($bt * $scale)) } } }
    }
    $st.Dispose()
    $time = ''; $rows = $lines | Where-Object { $_.text -match '^[^A-Za-z]*$|^[\dOoIl\s.:/|]*$' -and ($_.text -replace '\D').Length -ge 4 -and $_.box[1] -gt 60 } | Sort-Object { -($_.text -replace '\D').Length } | Select-Object -First 3
    if ($rows -and [Windows.Media.Ocr.OcrEngine]::IsLanguageSupported((New-Object Windows.Globalization.Language 'zh-Hans-CN'))) {
      $all = [Drawing.Image]::FromFile($full)
      foreach ($row in $rows) { if ($time) { break }; $x0 = [Math]::Max(0, [int](($row.box[0] - 12) / $scale)); $y0 = [Math]::Max(0, [int](($row.box[1] - 8) / $scale)); $cw = [Math]::Min($all.Width - $x0, [int](([Math]::Max($row.box[2] - $row.box[0], 17 * ($row.box[3] - $row.box[1])) + 24) / $scale)); $ch = [Math]::Min($all.Height - $y0, [int](($row.box[3] - $row.box[1] + 16) / $scale))
      foreach ($zoom in 6, 2, 4) {
        $big = New-Object Drawing.Bitmap ($cw * $zoom), ($ch * $zoom); $g = [Drawing.Graphics]::FromImage($big); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($all, (New-Object Drawing.Rectangle 0, 0, $big.Width, $big.Height), $x0, $y0, $cw, $ch, 'Pixel'); $g.Dispose(); $big.Save("$Out.time.png", [Drawing.Imaging.ImageFormat]::Png); $big.Dispose()
        $sb = Open-Picture "$Out.time.png"; $read = (Await ([Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage((New-Object Windows.Globalization.Language 'zh-Hans-CN')).RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])).Text; $script:st.Dispose(); Remove-Item "$Out.time.png" -Confirm:$false
        $n = ($read -replace '[Oo]', '0') -replace '\D'; if ($n.Length -eq 16) { $time = $n.Substring(0, 8) -replace '(..)(..)(..)(..)', '$1:$2:$3:$4'; break }   # both times, every digit: otherwise not trusted
      } }
      $all.Dispose()
    }
    Remove-Item $full -Confirm:$false
    Reply @{ width = $iw; height = $ih; left = $r.L; top = $r.T; pixels = @($w, ($r.B - $r.T)); windows = $wins.Count; lines = $lines; time = $time }
  }
}
Reply @{ error = 'Unknown action' }
