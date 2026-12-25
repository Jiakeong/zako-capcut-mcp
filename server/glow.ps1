# A soft, many-coloured light around CapCut's window while Claude is working in it. It breathes slowly, and small points of light float along it.
param([string]$Beat = '', [string]$Render = '', [int]$W = 1440, [int]$H = 776, [double]$At = 2, [string]$RenderCursor = '', [string]$Skin = 'amber')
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
  [DllImport("user32.dll")] static extern bool GetLayeredWindowAttributes(IntPtr h, out uint k, out byte a, out uint f);
  static bool Clear(IntPtr h) { uint k, f; byte a; return GetLayeredWindowAttributes(h, out k, out a, out f) && (f & 2) != 0 && a == 0; } // being used while minimised: nothing to see, so no edge
  public static void Dpi() { SetProcessDpiAwarenessContext(new IntPtr(-4)); }

  const int Out = 26, In = 80, Fine = 22, N = 2048;
  const double Tau = Math.PI * 2;
  static double[][] Pal = { new double[]{255,150,64}, new double[]{255,58,92}, new double[]{246,66,190}, new double[]{158,84,255}, new double[]{58,120,255}, new double[]{64,214,255}, new double[]{150,130,255}, new double[]{255,92,130} };
  // The other looks have their own colours; amber keeps the many colours it always had.
  public static void Dress(string skin) {
    if (skin == "aurora") Pal = new[] { new double[]{138,92,255}, new double[]{200,96,255}, new double[]{255,110,200}, new double[]{255,150,130}, new double[]{190,110,255}, new double[]{96,120,255}, new double[]{64,206,255}, new double[]{120,140,255} };
    if (skin == "night") Pal = new[] { new double[]{36,226,130}, new double[]{20,184,110}, new double[]{130,255,150}, new double[]{40,240,170}, new double[]{16,160,96}, new double[]{70,250,140}, new double[]{170,255,110}, new double[]{24,200,130} };
  }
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
    static readonly float[] E = Table(); static float[] Table() { var e = new float[4097]; for (int i = 0; i < 4096; i++) e[i] = (float)Math.Exp(-i / 256.0); return e; }
    static float Exp(float x) { int i = (int)(x * 256f); return i < 4096 ? E[i] : 0f; }
    static double Hue(double u, int c) { u -= Math.Floor(u); double f = u * Pal.Length; int a = (int)f % Pal.Length, b = (a + 1) % Pal.Length; f -= Math.Floor(f); f = f * f * (3 - 2 * f); return Pal[a][c] + (Pal[b][c] - Pal[a][c]) * f; }
    // One breath takes five seconds: in a little faster than out, never quite dark.
    public static double Breath(double t) { double p = t / 5.0; p -= Math.Floor(p); p = p < .42 ? p / .42 : 1 - (p - .42) / .58; return p * p * (3 - 2 * p); }
    public void Draw(double t) {
      float br = (float)Breath(t), strong = .34f + .32f * br, wide = 1.12f - .24f * br; // a deeper breath is brighter and reaches further
      var cr = new float[N]; var cg = new float[N]; var cb = new float[N]; var near = new float[N]; var line = new float[N];
      for (int n = 0; n < N; n++) {
        double u = (double)n / N, a = Tau * u, q = u - t * .045 + .05 * Math.Sin(2 * a + t * .5);
        cr[n] = (float)Hue(q - .012, 0); cg[n] = (float)Hue(q, 1); cb[n] = (float)Hue(q + .012, 2);
        near[n] = wide / (float)(15 + 6 * Math.Sin(3 * a + t * .7) + 3 * Math.Sin(5 * a - t * .5)); line[n] = (.16f + .16f * br) * (float)(.5 + .5 * Math.Pow(.5 + .5 * Math.Cos(2 * a - t * .5), 3));
      }
      for (int j = 0; j < idx.Length; j++) {
        int n = pos[j], k = idx[j]; float d = dist[j], x = d - 1.5f, i1 = near[n];
        float g = (d >= 0 ? .80f * Exp(d * i1) + .24f * Exp(d * i1 / 2.6f) : .80f * Exp(-d * i1 / .5f)) * strong * soft[j], white = x < 6 && x > -6 ? Exp(x * x / 2.6f) * line[n] * soft[j] : 0;
        float m = g * (1 - white), v = 255 * white; int px = ((int)((m + white) * 255) << 24) | ((int)(cr[n] * m + v) << 16) | ((int)(cg[n] * m + v) << 8) | (int)(cb[n] * m + v);
        Px[k] = px; if (j >= fine) { Px[k + 1] = px; Px[k + W] = px; Px[k + W + 1] = px; }
      }
      Motes(t, br);
    }
    // Points of light: each has its own slow way along the edge, drifts in and out, and comes and goes. All stay in the part that is drawn anew each time.
    static double Frac(double v) { return v - Math.Floor(v); }
    void Motes(double t, float br) {
      int w = W - Out * 2, h = H - Out * 2, many = Math.Min(90, (w + h) / 38);
      for (int i = 0; i < many; i++) {
        double s1 = Frac(i * .754877 + .13), s2 = Frac(i * .569840 + .41), s3 = Frac(i * .381966 + .77), life = Frac(t / (5 + 5 * s1) + s2), show = Math.Sin(life * Math.PI); show *= show;
        double far = -12 + 74 * Math.Pow(s2, 1.5) + 7 * Math.Sin(t * (.35 + .3 * s3) + i * 2.1); far = Math.Max(-17, Math.Min(In - 13, far));
        double iw = w - 2 * far, ih = h - 2 * far, at = Frac(i * .618034 + t * (.0016 + .0030 * s3) * (i % 2 == 0 ? 1 : -1)) * 2 * (iw + ih), x, y;
        if (at < iw) { x = far + at; y = far; } else if (at < iw + ih) { x = far + iw; y = far + at - iw; } else if (at < 2 * iw + ih) { x = far + iw - (at - iw - ih); y = far + ih; } else { x = far; y = far + ih - (at - 2 * iw - ih); }
        x += Out; y += Out; double q = Math.Atan2((y - H / 2.0) / H, (x - W / 2.0) / W) / Tau + .5 - t * .045; float size = (float)(1.1 + 1.5 * s3), top = (float)(show * (.55 + .30 * br));
        float c0 = (float)Hue(q, 0), c1 = (float)Hue(q, 1), c2 = (float)Hue(q, 2); int reach = 8, x0 = (int)x, y0 = (int)y;
        for (int yy = y0 - reach; yy <= y0 + reach; yy++) for (int xx = x0 - reach; xx <= x0 + reach; xx++) {
          if (xx < 0 || yy < 0 || xx >= W || yy >= H) continue; float dx = (float)(xx + .5 - x), dy = (float)(yy + .5 - y), z = dx * dx + dy * dy; if (z > 60) continue;
          float core = Exp(z / (size * size)), a = top * Math.Min(1, core + .26f * Exp(z / (size * size * 6)) * (1 - z / 60)), l = .30f + .55f * core; if (a < .004f) continue;
          int k = yy * W + xx, p = Px[k]; float keep = 1 - a;
          Px[k] = ((int)((p >> 24 & 255) * keep + 255 * a) << 24) | ((int)((p >> 16 & 255) * keep + (c0 + (255 - c0) * l) * a) << 16) | ((int)((p >> 8 & 255) * keep + (c1 + (255 - c1) * l) * a) << 8) | (int)((p & 255) * keep + (c2 + (255 - c2) * l) * a);
        }
      }
    }
  }
  // Claude's own pointer: a black dot with a white rim. It pulls a white tail behind it, which catches up when it stops; a click squeezes it and sends out a ring.
  public class Dot {
    public const int S = 420; const float Rad = 15f; public double X, Y, Hit = 9; double tx, ty, vx, vy;
    public void Jump(double x, double y) { X = tx = x; Y = ty = y; vx = vy = 0; }
    public void Move(double x, double y, double dt) {
      X = x; Y = y; Hit += dt; for (int i = 0; i < 6; i++) { double q = dt / 6; vx += ((X - tx) * 190 - vx * 21) * q; vy += ((Y - ty) * 190 - vy * 21) * q; tx += vx * q; ty += vy * q; }
      double dx = tx - X, dy = ty - Y, d = Math.Sqrt(dx * dx + dy * dy); if (d > 120) { tx = X + dx * 120 / d; ty = Y + dy * 120 / d; }
    }
    static void Disc(Graphics g, Brush b, float x, float y, float r) { g.FillEllipse(b, x - r, y - r, r * 2, r * 2); }
    static void Capsule(Graphics g, Color c, float x0, float y0, float x1, float y1, float r) { if (Math.Abs(x0 - x1) + Math.Abs(y0 - y1) < .3f) { using (var b = new SolidBrush(c)) Disc(g, b, x0, y0, r); return; } using (var p = new Pen(c, r * 2) { StartCap = LineCap.Round, EndCap = LineCap.Round }) g.DrawLine(p, x0, y0, x1, y1); }
    public void Draw(Graphics g, double t) {
      g.Clear(Color.Transparent); g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality; float c = S / 2f, x = c + (float)(tx - X), y = c + (float)(ty - Y), k = Hit < .3 ? (float)(1 - .26 * Math.Sin(Hit / .3 * Math.PI)) : 1, r = Rad * k;
      if (Hit < .7) { double z = Hit / .7, o = 1 - Math.Pow(1 - z, 3); float q = (float)(Rad + 4 + 34 * o); int a = (int)(230 * (1 - z)); using (var p = new Pen(Color.FromArgb(a / 3, 20, 20, 22), (float)(6 - 4 * z))) g.DrawEllipse(p, c - q, c - q, q * 2, q * 2); using (var p = new Pen(Color.FromArgb(a, 255, 255, 255), (float)(3.4 - 2.4 * z))) g.DrawEllipse(p, c - q, c - q, q * 2, q * 2); }
      for (int i = 4; i >= 1; i--) Capsule(g, Color.FromArgb(16, 0, 0, 0), c, c + 1.5f, x, y + 1.5f, r + 2 + i * 1.7f); // a soft shadow, so that it also shows on white
      float hang = (float)(1.6 * Math.Max(0, 1 - Math.Sqrt((x - c) * (x - c) + (y - c) * (y - c)) / 8)); // at rest the rim is a little thicker below
      Capsule(g, Color.White, c, c + hang, x, y + hang, r + 2.2f);
      using (var b = new SolidBrush(Color.FromArgb(255, 24, 24, 26))) Disc(g, b, c, c, r);
    }
  }
  class Layer : Form {
    public Layer() { FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; Location = new Point(-32000, -32000); Text = "Zako CapCut pointer"; }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams { get { var c = base.CreateParams; c.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000; return c; } }
  }
  Layer layer; Dot dot; IntPtr cdib, cbits; Graphics cg; Bitmap cbmp; string order = ""; double cfade, from0x, from0y, tox, toy, began = -9, ending; bool pressed = true, ready;
  // The order file holds "x y kind id" in window pixels, written by window.ps1 just before it acts.
  void Pointer(double now, double dt, R win, bool seen, bool live) {
    string o = order; try { if (tick % 2 == 0 && (DateTime.UtcNow - File.GetLastWriteTimeUtc(beat + ".cur")).TotalSeconds < 6) o = File.ReadAllText(beat + ".cur").Trim(); } catch { }
    if (o != order && seen) { var a = o.Split(' '); int x, y; if (a.Length == 4 && int.TryParse(a[0], out x) && int.TryParse(a[1], out y)) {
      order = o;
      if (layer == null) { layer = new Layer(); layer.Show(); SetWindowDisplayAffinity(layer.Handle, 0x11); dot = new Dot(); var dc = GetDC(IntPtr.Zero); cdib = CreateDIBSection(dc, new int[] { 40, Dot.S, -Dot.S, 1 | (32 << 16), 0, 0, 0, 0, 0, 0 }, 0, out cbits, IntPtr.Zero, 0); ReleaseDC(IntPtr.Zero, dc); cbmp = new Bitmap(Dot.S, Dot.S, Dot.S * 4, PixelFormat.Format32bppPArgb, cbits); cg = Graphics.FromImage(cbmp); }
      if (cfade <= 0) dot.Jump(ready ? tox : (win.Rt - win.L) / 2.0, ready ? toy : (win.B - win.T) / 2.0);
      from0x = dot.X; from0y = dot.Y; tox = x; toy = y; began = now; pressed = a[2] != "click"; ending = now + 3.2; ready = true;
    } }
    if (layer == null) return;
    bool on = seen && live && now < ending; if (!on && cfade <= 0) { if (timer.Interval != 60) timer.Interval = 60; return; }
    if (timer.Interval != 30) timer.Interval = 30;
    cfade = seen ? Math.Max(0, Math.Min(1, cfade + (on ? dt / .22 : -dt / .5))) : 0;
    double k = Math.Min(1, (now - began) / .6), z = 1 - Math.Pow(1 - k, 3); dot.Move(from0x + (tox - from0x) * z, from0y + (toy - from0y) * z, dt);
    if (!pressed && k >= 1) { pressed = true; dot.Hit = 0; }
    dot.Draw(cg, still ? 2 : now); cg.Flush(FlushIntention.Sync);
    Blit(layer.Handle, cdib, win.L + (int)dot.X - Dot.S / 2, win.T + (int)dot.Y - Dot.S / 2, Dot.S, Dot.S, (byte)(255 * cfade)); Above(layer.Handle, Handle);
  }
  static void Above(IntPtr me, IntPtr under) { var prev = GetWindow(under, 3); if (prev != me) SetWindowPos(me, prev == IntPtr.Zero || (GetWindowLong(prev, -20) & 8) != 0 ? IntPtr.Zero : prev, 0, 0, 0, 0, 0x13); }
  static void Blit(IntPtr h, IntPtr bmp, int x, int y, int w, int t, byte alpha) {
    var screen = GetDC(IntPtr.Zero); var mem = CreateCompatibleDC(screen); var old = SelectObject(mem, bmp);
    var p = new Pt { X = x, Y = y }; var s = new Size(w, t); var z = new Pt(); var b = new Bf { Alpha = alpha, Format = 1 };
    UpdateLayeredWindow(h, screen, ref p, ref s, mem, ref z, 0, ref b, 2); SelectObject(mem, old); DeleteDC(mem); ReleaseDC(IntPtr.Zero, screen);
  }
  public static void SaveCursor(string file) {
    using (var b = new Bitmap(Dot.S * 4, Dot.S, PixelFormat.Format32bppPArgb)) using (var all = Graphics.FromImage(b)) {
      var w = new Dot(); all.Clear(Color.White); all.FillRectangle(new SolidBrush(Color.FromArgb(32, 34, 40)), Dot.S, 0, Dot.S * 3, Dot.S);
      for (int i = 0; i < 4; i++) using (var one = new Bitmap(Dot.S, Dot.S, PixelFormat.Format32bppPArgb)) using (var g = Graphics.FromImage(one)) {
        w.Jump(0, 0); w.Hit = 9; if (i == 1 || i == 0) for (int n = 1; n <= 6; n++) w.Move(-n * 20, -n * 8, .03); if (i == 3) w.Hit = .3; w.Draw(g, 2); all.DrawImage(one, Dot.S * i, 0); }
      b.Save(file, ImageFormat.Png); }
  }
  [DllImport("user32.dll")] static extern bool SetWindowDisplayAffinity(IntPtr h, uint a);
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
  protected override void OnShown(EventArgs e) { base.OnShown(e); SetWindowDisplayAffinity(Handle, 0x11); timer.Start(); }
  void Step() {
    double now = clock.Elapsed.TotalSeconds, dt = Math.Min(.2, now - last); last = now;
    bool live; try { live = File.Exists(beat) && (DateTime.UtcNow - File.GetLastWriteTimeUtc(beat)).TotalSeconds < 6; } catch { live = false; }
    if (tick++ % 50 == 0 || (tick % 10 == 0 && (target == IntPtr.Zero || !IsWindowVisible(target)))) target = Find();
    R r = new R(); bool seen = target != IntPtr.Zero && IsWindowVisible(target) && !IsIconic(target) && !Clear(target) && GetWindowRect(target, out r);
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
    var p = new Art(w, h); p.Draw(t); var sw = Stopwatch.StartNew(); for (int i = 0; i < 10; i++) p.Draw(t); Console.WriteLine("ms per frame " + sw.ElapsedMilliseconds / 10.0);
    using (var b = new Bitmap(p.W, p.H, PixelFormat.Format32bppPArgb)) { var d = b.LockBits(new Rectangle(0, 0, p.W, p.H), ImageLockMode.WriteOnly, b.PixelFormat); Marshal.Copy(p.Px, 0, d.Scan0, p.Px.Length); b.UnlockBits(d); b.Save(file, ImageFormat.Png); }
  }
}
'@
[Glow]::Dpi(); [Glow]::Dress($Skin)
if ($RenderCursor) { [Glow]::SaveCursor($RenderCursor); exit 0 }
if ($Render) { [Glow]::Save($Render, $W, $H, $At); exit 0 }
$first = $false; $lock = New-Object Threading.Mutex $true, 'Local\ZakoCapcutGlow', ([ref]$first)
if (-not $first) { exit 0 }
[Windows.Forms.Application]::Run((New-Object Glow $Beat))
$lock.ReleaseMutex()
