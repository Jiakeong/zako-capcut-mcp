# A moving, coloured glass edge around CapCut's window while Claude is working in it.
# Click-through, never takes focus, stays directly above CapCut (not above other apps), and ends by itself.
param([string]$Beat = '', [string]$Render = '', [int]$W = 1440, [int]$H = 776, [double]$At = 2, [string]$RenderCursor = '')
$ErrorActionPreference = 'Stop'
Add-Type -ReferencedAssemblies System.Drawing, System.Windows.Forms @'
using System; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.IO; using System.Runtime.InteropServices; using System.Windows.Forms;
public class Glow : Form {
  [StructLayout(LayoutKind.Sequential)] struct R { public int L, T, Rt, B; }
  [StructLayout(LayoutKind.Sequential)] struct Pt { public int X, Y; }
  [StructLayout(LayoutKind.Sequential, Pack = 1)] struct Bf { public byte Op, Flags, Alpha, Format; }
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int t, uint f);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
  [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
  [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
  [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
  [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
  [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
  [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, int[] info, uint use, out IntPtr bits, IntPtr s, uint o);
  [DllImport("user32.dll")] static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dst, ref Pt p, ref Size s, IntPtr src, ref Pt sp, int key, ref Bf b, uint f);
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }

  const int Out = 26, In = 80, Fine = 22, N = 2048; const double Tau = Math.PI * 2;
  static readonly double[][] Pal = { new double[]{255,150,64}, new double[]{255,58,92}, new double[]{246,66,190}, new double[]{158,84,255}, new double[]{58,120,255}, new double[]{64,214,255}, new double[]{150,130,255}, new double[]{255,92,130} };
  // The drawing: which pixels are near the edge, how far, and where around the window.
  public class Art {
    public int W, H; public int[] Px; int[] idx; float[] dist; short[] pos; float[] soft; int fine; // the first `fine` are single pixels, the rest 2x2 blocks of soft light
    public Art(int w, int h) {
      W = w + Out * 2; H = h + Out * 2; Px = new int[W * H];
      var i = new List<int>(); var d = new List<float>(); var p = new List<short>(); var s = new List<float>(); double r = 9;
      Func<double, double, double> far = (x, y) => { double qx = Math.Abs(x - W / 2.0) - w / 2.0 + r, qy = Math.Abs(y - H / 2.0) - h / 2.0 + r, ax = Math.Max(qx, 0), ay = Math.Max(qy, 0); return r - Math.Sqrt(ax * ax + ay * ay) - Math.Min(Math.Max(qx, qy), 0); };
      Action<int, int, double, double, double> put = (x, y, cx, cy, v) => {
        double u = Math.Atan2((cy - H / 2.0) / H, (cx - W / 2.0) / W) / Tau + .5, e = v < 0 ? 1 + v / Out : 1 - v / In; e = e * e * (3 - 2 * e);
        i.Add(y * W + x); d.Add((float)v); p.Add((short)Math.Min(N - 1, (int)(u * N))); s.Add((float)e);
      };
      Func<int, int, bool> soften = (x, y) => x + 1 < W && y + 1 < H && far(x + 1, y + 1) > Fine + 2;
      for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double v = far(x + .5, y + .5); if (v >= -Out && v <= In + 2 && !soften(x & ~1, y & ~1)) put(x, y, x + .5, y + .5, v); }
      fine = i.Count;
      for (int y = 0; y + 1 < H; y += 2) for (int x = 0; x + 1 < W; x += 2) { double v = far(x + 1, y + 1); if (v <= In && soften(x, y)) put(x, y, x + 1, y + 1, v); }
      idx = i.ToArray(); dist = d.ToArray(); pos = p.ToArray(); soft = s.ToArray();
    }
    static double Hue(double u, int c) { u -= Math.Floor(u); double f = u * Pal.Length; int a = (int)f % Pal.Length, b = (a + 1) % Pal.Length; f -= Math.Floor(f); f = f * f * (3 - 2 * f); return Pal[a][c] + (Pal[b][c] - Pal[a][c]) * f; }
    static readonly float[] E = Table(); static float[] Table() { var e = new float[4097]; for (int i = 0; i < 4096; i++) e[i] = (float)Math.Exp(-i / 256.0); return e; }
    static float Exp(float x) { int i = (int)(x * 256f); return i < 4096 ? E[i] : 0f; }
    public void Draw(double t) {
      var c = new double[3][]; for (int k = 0; k < 3; k++) c[k] = new double[N];
      var wide = new double[N]; var spec = new double[N]; var lens = new double[N];
      for (int n = 0; n < N; n++) {
        double u = (double)n / N, a = Tau * u, q = u - t * .07 + .05 * Math.Sin(2 * a + t * .8);
        for (int k = 0; k < 3; k++) c[k][n] = Hue(q + (k - 1) * .012, k);
        wide[n] = 15 + 7 * Math.Sin(3 * a + t * 1.15) + 4 * Math.Sin(5 * a - t * .85);
        spec[n] = Math.Pow(.5 + .5 * Math.Cos(2 * a - t * .75), 7) + .5 * Math.Pow(.5 + .5 * Math.Cos(3 * a + t * .55), 12);
        lens[n] = 10 + 3 * Math.Sin(2 * a + t * .9);
      }
      var cr = new float[N]; var cg = new float[N]; var cb = new float[N]; var i1 = new float[N]; var i2 = new float[N]; var i3 = new float[N]; var sp = new float[N]; var ln = new float[N];
      for (int n = 0; n < N; n++) { cr[n] = (float)c[0][n]; cg[n] = (float)c[1][n]; cb[n] = (float)c[2][n]; i1[n] = (float)(1 / wide[n]); i2[n] = i1[n] / 2.6f; i3[n] = i1[n] / .42f; sp[n] = (float)spec[n]; ln[n] = (float)lens[n]; }
      for (int j = 0; j < idx.Length; j++) {
        int n = pos[j]; float d = dist[j], g, white = 0, x = d - 1.6f;
        g = d >= 0 ? .80f * Exp(d * i1[n]) + .22f * Exp(d * i2[n]) : .72f * Exp(-d * i3[n]);
        if (x < 6 && x > -6) white = Exp(x * x / 2.6f) * (.35f + .6f * sp[n]);
        x = d - ln[n]; if (x < 9 && x > -9) white += Exp(x * x / 7f) * (.05f + .38f * sp[n]);
        g *= soft[j]; white *= soft[j]; if (g > 1) g = 1; if (white > 1) white = 1;
        float m = g * (1 - white), v = 255 * white;
        int px = ((int)((m + white) * 255) << 24) | ((int)(cr[n] * m + v) << 16) | ((int)(cg[n] * m + v) << 8) | (int)(cb[n] * m + v), k = idx[j];
        Px[k] = px; if (j >= fine) { Px[k + 1] = px; Px[k + W] = px; Px[k + W + 1] = px; }
      }
    }
  }
  // Claude's own pointer: a small arrow in a field of drifting dashes that lag behind it and are pushed out by a click.
  public class Swarm {
    public const int S = 520; struct Dot { public double R, A, X, Y, Lag, Seed; }
    readonly Dot[] dots; public double X, Y, Hit = 9; readonly Pen pen = new Pen(Color.White) { StartCap = LineCap.Round, EndCap = LineCap.Round }; readonly GraphicsPath arrow = new GraphicsPath();
    public Swarm() {
      var l = new List<Dot>(); var rnd = new Random(7);
      for (int ring = 0; ring < 11; ring++) { double r = 50 + ring * 17; int n = (int)(r * Tau / 21); for (int k = 0; k < n; k++) l.Add(new Dot { R = r + rnd.NextDouble() * 5, A = Tau * (k + ring * .5) / n + rnd.NextDouble() * .05, Lag = 15 - ring * .95 + rnd.NextDouble() * 2, Seed = rnd.NextDouble() * Tau }); }
      dots = l.ToArray(); arrow.AddPolygon(new PointF[] { new PointF(0, 0), new PointF(0, 25), new PointF(6.2f, 19.6f), new PointF(10.4f, 29), new PointF(15, 27), new PointF(10.8f, 17.8f), new PointF(18.6f, 17.4f) });
    }
    public void Jump(double x, double y) { X = x; Y = y; for (int i = 0; i < dots.Length; i++) { dots[i].X = x; dots[i].Y = y; } }
    public void Move(double x, double y, double dt) { X = x; Y = y; Hit += dt; for (int i = 0; i < dots.Length; i++) { double k = 1 - Math.Exp(-dots[i].Lag * dt); dots[i].X += (x - dots[i].X) * k; dots[i].Y += (y - dots[i].Y) * k; } }
    public void Draw(Graphics g, double t) {
      g.Clear(Color.Transparent); g.SmoothingMode = SmoothingMode.AntiAlias; double wave = 78 + 26 * Math.Sin(t * 1.1);
      foreach (var d in dots) {
        double a = d.A + t * (.10 + 6 / d.R), r = d.R + 5 * Math.Sin(t * 1.6 + d.Seed) + 7 * Math.Sin(3 * a + t * .9), near = Math.Exp(-Math.Pow((r - wave - 22 * Math.Sin(2 * a - t * .7)) / 34, 2)), kick = 0;
        if (Hit < 1.1) { double z = (r - 40 - Hit * 260) / 34; kick = Math.Exp(-z * z) * (1 - Hit / 1.1); r += 20 * kick; }
        double x = S / 2.0 + d.X - X + r * Math.Cos(a), y = S / 2.0 + d.Y - Y + r * Math.Sin(a), edge = Math.Min(Math.Min(x, y), Math.Min(S - x, S - y));
        double len = .6 + 7 * near + 6 * kick, al = Math.Min(1, (.45 + .55 * near + .6 * kick) * Math.Max(0, 1 - (r - 60) / 185)) * Math.Min(1, Math.Max(0, edge / 24)); if (al < .02) continue;
        double m = Math.Pow(.5 + .5 * Math.Cos(a - .5 - .25 * Math.Sin(t * .6)), 3.2); m = Math.Min(1, m * 1.25);
        int cr = (int)(m < .5 ? 46 + (138 - 46) * m * 2 : 138 + (236 - 138) * (m * 2 - 1)), cg = (int)(m < .5 ? 128 + (92 - 128) * m * 2 : 92 + (58 - 92) * (m * 2 - 1)), cb = (int)(m < .5 ? 255 + (214 - 255) * m * 2 : 214 + (88 - 214) * (m * 2 - 1));
        double q = a + .55 * Math.Sin(t * .8 + r * .02), dx = Math.Cos(q) * len / 2, dy = Math.Sin(q) * len / 2; // dashes point away from the pointer, leaning with the flow
        pen.Color = Color.FromArgb((int)(al * 255), cr, cg, cb); pen.Width = (float)(1.7 + 3.1 * near + 1.6 * kick); g.DrawLine(pen, (float)(x - dx), (float)(y - dy), (float)(x + dx), (float)(y + dy));
      }
      var st = g.Save(); g.TranslateTransform(S / 2f, S / 2f); float c = Hit < .22 ? (float)(1 - .16 * Math.Sin(Hit / .22 * Math.PI)) : 1; g.ScaleTransform(c, c);
      using (var b = new LinearGradientBrush(new Rectangle(-2, -2, 24, 34), Color.FromArgb(255, 74, 144, 255), Color.FromArgb(255, 236, 72, 140), 62f)) g.FillPath(b, arrow);
      using (var p = new Pen(Color.FromArgb(245, 255, 255, 255), 2f) { LineJoin = LineJoin.Round }) g.DrawPath(p, arrow); g.Restore(st);
    }
  }
  class Layer : Form {
    public Layer() { FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; Location = new Point(-32000, -32000); Text = "Zako CapCut pointer"; }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams { get { var c = base.CreateParams; c.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000; return c; } }
  }
  Layer layer; Swarm swarm; IntPtr cdib, cbits; Graphics cg; Bitmap cbmp; string order = ""; double cfade, from0x, from0y, tox, toy, began = -9, ending; bool pressed = true, ready;
  // The order file holds "x y kind id" in window pixels, written by window.ps1 just before it acts.
  void Pointer(double now, double dt, R win, bool seen, bool live) {
    string o = order; try { if (tick % 2 == 0 && (DateTime.UtcNow - File.GetLastWriteTimeUtc(beat + ".cur")).TotalSeconds < 6) o = File.ReadAllText(beat + ".cur").Trim(); } catch { }
    if (o != order && seen) { var a = o.Split(' '); int x, y; if (a.Length == 4 && int.TryParse(a[0], out x) && int.TryParse(a[1], out y)) {
      order = o;
      if (layer == null) { layer = new Layer(); layer.Show(); swarm = new Swarm(); var dc = GetDC(IntPtr.Zero); cdib = CreateDIBSection(dc, new int[] { 40, Swarm.S, -Swarm.S, 1 | (32 << 16), 0, 0, 0, 0, 0, 0 }, 0, out cbits, IntPtr.Zero, 0); ReleaseDC(IntPtr.Zero, dc); cbmp = new Bitmap(Swarm.S, Swarm.S, Swarm.S * 4, PixelFormat.Format32bppPArgb, cbits); cg = Graphics.FromImage(cbmp); }
      if (cfade <= 0) swarm.Jump(ready ? tox : (win.Rt - win.L) / 2.0, ready ? toy : (win.B - win.T) / 2.0);
      from0x = swarm.X; from0y = swarm.Y; tox = x; toy = y; began = now; pressed = a[2] != "click"; ending = now + 3.2; ready = true;
    } }
    if (layer == null) return;
    bool on = seen && live && now < ending; if (!on && cfade <= 0) { if (timer.Interval != 60) timer.Interval = 60; return; }
    if (timer.Interval != 30) timer.Interval = 30;
    cfade = seen ? Math.Max(0, Math.Min(1, cfade + (on ? dt / .22 : -dt / .5))) : 0;
    double k = Math.Min(1, (now - began) / .6), z = 1 - Math.Pow(1 - k, 3); swarm.Move(from0x + (tox - from0x) * z, from0y + (toy - from0y) * z, dt);
    if (!pressed && k >= 1) { pressed = true; swarm.Hit = 0; }
    swarm.Draw(cg, still ? 2 : now); cg.Flush(FlushIntention.Sync);
    Blit(layer.Handle, cdib, win.L + (int)swarm.X - Swarm.S / 2, win.T + (int)swarm.Y - Swarm.S / 2, Swarm.S, Swarm.S, (byte)(255 * cfade)); Above(layer.Handle, Handle);
  }
  static void Above(IntPtr me, IntPtr under) { var prev = GetWindow(under, 3); if (prev != me) SetWindowPos(me, prev == IntPtr.Zero || (GetWindowLong(prev, -20) & 8) != 0 ? IntPtr.Zero : prev, 0, 0, 0, 0, 0x13); }
  static void Blit(IntPtr h, IntPtr bmp, int x, int y, int w, int t, byte alpha) {
    var screen = GetDC(IntPtr.Zero); var mem = CreateCompatibleDC(screen); var old = SelectObject(mem, bmp);
    var p = new Pt { X = x, Y = y }; var s = new Size(w, t); var z = new Pt(); var b = new Bf { Alpha = alpha, Format = 1 };
    UpdateLayeredWindow(h, screen, ref p, ref s, mem, ref z, 0, ref b, 2); SelectObject(mem, old); DeleteDC(mem); ReleaseDC(IntPtr.Zero, screen);
  }
  public static void SaveCursor(string file) {
    using (var b = new Bitmap(Swarm.S * 3, Swarm.S, PixelFormat.Format32bppPArgb)) using (var all = Graphics.FromImage(b)) {
      var w = new Swarm(); all.Clear(Color.White); all.FillRectangle(new SolidBrush(Color.FromArgb(32, 34, 40)), Swarm.S, 0, Swarm.S * 2, Swarm.S);
      for (int i = 0; i < 3; i++) using (var one = new Bitmap(Swarm.S, Swarm.S, PixelFormat.Format32bppPArgb)) using (var g = Graphics.FromImage(one)) {
        w.Jump(0, 0); w.Hit = 9; if (i == 1) for (int n = 1; n <= 8; n++) w.Move(n * 28, n * 9, .016); if (i == 2) w.Hit = .3;
        var q = Stopwatch.StartNew(); w.Draw(g, 2 + i); Console.WriteLine("pointer ms " + q.Elapsed.TotalMilliseconds.ToString("0.0")); all.DrawImage(one, Swarm.S * i, 0); }
      b.Save(file, ImageFormat.Png); }
  }
  static readonly Dictionary<int, bool> known = new Dictionary<int, bool>(); // checking a program's path is slow, so once each
  static IntPtr Find() {
    var ids = new HashSet<uint>(); string home = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "CapCut\\Apps\\");
    foreach (var p in Process.GetProcessesByName("CapCut")) { bool ok; if (!known.TryGetValue(p.Id, out ok)) { try { ok = p.MainModule.FileName.StartsWith(home, StringComparison.OrdinalIgnoreCase); } catch { ok = false; } known[p.Id] = ok; } if (ok) ids.Add((uint)p.Id); p.Dispose(); }
    IntPtr best = IntPtr.Zero; long area = 0;
    if (ids.Count > 0) EnumWindows((h, l) => { uint p; R r; GetWindowThreadProcessId(h, out p); if (ids.Contains(p) && IsWindowVisible(h) && !IsIconic(h) && GetWindowRect(h, out r)) { long a = (long)(r.Rt - r.L) * (r.B - r.T); if (r.Rt - r.L > 400 && r.B - r.T > 300 && a > area) { area = a; best = h; } } return true; }, IntPtr.Zero);
    return best;
  }
  readonly string beat; readonly Stopwatch clock = Stopwatch.StartNew(); readonly Timer timer = new Timer(); readonly bool still = !SystemInformation.IsMenuAnimationEnabled && !SystemInformation.UIEffectsEnabled;
  double painted; Art paint; IntPtr target, dib, bits; double fade, last; int tick; bool drawn;
  public Glow(string file) { beat = file; FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; Location = new Point(-32000, -32000); Text = "Zako CapCut glow"; timer.Interval = 60; timer.Tick += (s, e) => Step(); }
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams { get { var c = base.CreateParams; c.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000; return c; } }
  protected override void OnShown(EventArgs e) { base.OnShown(e); timer.Start(); }
  void Step() {
    double now = clock.Elapsed.TotalSeconds, dt = Math.Min(.2, now - last); last = now;
    bool live; try { live = File.Exists(beat) && (DateTime.UtcNow - File.GetLastWriteTimeUtc(beat)).TotalSeconds < 6; } catch { live = false; }
    if (tick++ % 50 == 0 || (tick % 10 == 0 && (target == IntPtr.Zero || !IsWindowVisible(target)))) target = Find();
    R r = new R(); bool seen = target != IntPtr.Zero && IsWindowVisible(target) && !IsIconic(target) && GetWindowRect(target, out r);
    fade = Math.Max(0, Math.Min(1, fade + (live && seen ? dt / .5 : -dt / .7)));
    if (!live && fade <= 0) { timer.Stop(); Close(); return; }
    if (!seen) { fade = 0; if (drawn) Push(r, 0); Pointer(now, dt, r, false, live); return; }
    Pointer(now, dt, r, seen, live); if (now - painted < .055) return; painted = now;
    if (IsZoomed(target)) { var a = Screen.FromHandle(target).WorkingArea; r.L = Math.Max(r.L, a.Left); r.T = Math.Max(r.T, a.Top); r.Rt = Math.Min(r.Rt, a.Right); r.B = Math.Min(r.B, a.Bottom); } // a maximised window hangs over the screen edge
    int w = r.Rt - r.L, h = r.B - r.T;
    if (paint == null || paint.W != w + Out * 2 || paint.H != h + Out * 2) {
      paint = new Art(w, h); if (dib != IntPtr.Zero) DeleteObject(dib);
      var dc = GetDC(IntPtr.Zero); dib = CreateDIBSection(dc, new int[] { 40, paint.W, -paint.H, 1 | (32 << 16), 0, 0, 0, 0, 0, 0 }, 0, out bits, IntPtr.Zero, 0); ReleaseDC(IntPtr.Zero, dc); drawn = false;
    }
    if (!still || !drawn) { paint.Draw(still ? 2 : now); Marshal.Copy(paint.Px, 0, bits, paint.Px.Length); drawn = true; }
    Push(r, (byte)(255 * fade * fade * (3 - 2 * fade)));
    Above(Handle, target);
  }
  void Push(R r, byte alpha) {
    if (paint == null || dib == IntPtr.Zero) return;
    Blit(Handle, dib, r.L - Out, r.T - Out, paint.W, paint.H, alpha);
  }
  public static void Save(string file, int w, int h, double t) {
    var p = new Art(w, h); var sw = Stopwatch.StartNew(); for (int i = 0; i < 10; i++) p.Draw(t); Console.WriteLine("ms per frame " + sw.ElapsedMilliseconds / 10.0);
    using (var b = new Bitmap(p.W, p.H, PixelFormat.Format32bppPArgb)) { var d = b.LockBits(new Rectangle(0, 0, p.W, p.H), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(p.Px, 0, d.Scan0, p.Px.Length); b.UnlockBits(d); b.Save(file, ImageFormat.Png); }
  }
}
'@
[Glow]::Dpi()
if ($RenderCursor) { [Glow]::SaveCursor($RenderCursor); exit 0 }
if ($Render) { [Glow]::Save($Render, $W, $H, $At); exit 0 }
$first = $false; $lock = New-Object Threading.Mutex $true, 'Local\ZakoCapcutGlow', ([ref]$first)
if (-not $first) { exit 0 }
[Windows.Forms.Application]::Run((New-Object Glow $Beat))
$lock.ReleaseMutex()
