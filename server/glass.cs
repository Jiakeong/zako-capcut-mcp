// The glowing frosted glass of the sign and of the questions: softens and bends what is behind it, lit from inside by a warm light that follows the voice.
// It copies only the piece of the screen it covers, 20 times a second, to draw it bent. Nothing is saved or sent.
using System; using System.Runtime.InteropServices; using System.Text; using System.Windows; using System.Windows.Interop; using System.Windows.Media; using System.Windows.Media.Effects; using System.Windows.Media.Imaging; using System.Windows.Shapes;
public class GlassEffect : ShaderEffect {
  [DllImport("d3dcompiler_47.dll")] static extern int D3DCompile(byte[] s, IntPtr n, string name, IntPtr d, IntPtr i, string entry, string target, uint f1, uint f2, out IntPtr code, out IntPtr err);
  delegate IntPtr GetPtr(IntPtr t); delegate IntPtr GetSize(IntPtr t);
  static byte[] Bytes(IntPtr b) { IntPtr v = Marshal.ReadIntPtr(b); var p = (GetPtr)Marshal.GetDelegateForFunctionPointer(Marshal.ReadIntPtr(v, 3 * IntPtr.Size), typeof(GetPtr)); var z = (GetSize)Marshal.GetDelegateForFunctionPointer(Marshal.ReadIntPtr(v, 4 * IntPtr.Size), typeof(GetSize)); var a = new byte[(int)z(b)]; Marshal.Copy(p(b), a, 0, a.Length); return a; }
  const string Code = @"
sampler2D back : register(s0); float4 size : register(c0); float4 shape : register(c1); float4 live : register(c2); float4 lens : register(c3);
float3 see(float2 p) { return tex2Dlod(back, float4(saturate(p / size.xy), 0, 0)).rgb; }
float box(float2 p, float2 h, float r) { float2 q = abs(p) - h + r; return length(max(q, 0)) + min(max(q.x, q.y), 0) - r; }
float line1(float v, float w) { return exp(-v * v / (w * w)); }
static const float3 cream = float3(1, 1, 1), amber = float3(0.98, 0.66, 0.20), sun = float3(1.0, 0.84, 0.36);
float4 main(float2 uv : TEXCOORD) : COLOR {
  float2 p = uv * size.xy, c = shape.xy, h = max(shape.zw, 2), d = p - c; float t = live.x, loud = live.y, light = live.z, R = min(lens.w, min(h.x, h.y));
  // The colour runs from amber at the top to a soft yellow at the bottom; everything warm in here is made of it.
  // Body: frosted, with a warm light inside that drifts, and a clear thick edge that bends what is behind it.
  float sd = box(d, h, R) + loud * 1.6 * sin(p.x * 0.035 + t * 6) * saturate(1 - abs(d.x) / h.x);
  float2 N = normalize(float2(box(d + float2(1, 0), h, R) - box(d - float2(1, 0), h, R), box(d + float2(0, 1), h, R) - box(d - float2(0, 1), h, R)) + 1e-5);
  float3 warm = lerp(amber, sun, 0.5 + 0.5 * N.y);
  float e = -sd, inside = saturate(e + 0.5), T = min(h.y, 30), rim = pow(saturate(1 - e / T), 2);
  float3 soft = 0; for (int i = 0; i < 14; i++) { float a = i * 2.4, k = 2 + i * 1.15; soft += see(p + float2(cos(a), sin(a)) * k * 0.42); } soft /= 14;
  float2 b = p - N * rim * T * 1.7; float3 bent = float3(see(b - N * rim * 5).r, see(b).g, see(b + N * rim * 5).b);
  float ax = c.x - h.x * 0.5 + h.x * 0.22 * sin(t * 0.55), far = (p.x - ax) / (h.x * 1.05), glow = exp(-far * far);
  // Clear: what is behind comes through, only tinted. Over something dark it stays dark (the words are then white), over something light it is lifted a little.
  float dk = size.z; float3 clear1 = lerp(soft, bent, saturate(rim * 1.4)) * lerp(1, warm, 0.10 + 0.45 * rim);
  float3 col = lerp(lerp(clear1, cream, 0.26), clear1 * 0.74 + warm * (0.04 + 0.05 * glow), dk) + warm * loud * 0.10 * glow;
  float side = 0.5 + 0.5 * N.y * sin(t * 0.4) + 0.3 * N.x * cos(t * 0.4);
  // Liquid: tinted deeper where the glass is thick, a sheen on the upper half, light gathered along the bottom, and glints that run round.
  col = lerp(col, warm, 0.20 * rim);
  float up = saturate(-d.y / h.y), low = saturate(d.y / h.y), run1 = pow(0.5 + 0.5 * cos(d.x / h.x * 2.4 - t * 0.7), 8), run2 = pow(0.5 + 0.5 * cos(d.x / h.x * 2.4 + t * 0.5 + 2), 8);
  col += smoothstep(4, 9, e) * (1 - smoothstep(0.30, 0.42, 1 - up)) * lerp(0.16, 0.09, dk) + line1(e - 6, 2.0) * (up * (0.30 + 0.60 * run1) + low * 0.55 * run2) + warm * line1(e - 11, 5) * low * 0.26;
  col = lerp(col, warm, 0.80 * line1(e - 1.5, 1.4)); col += line1(e - 1.6, 0.9) * 0.45 * saturate(side) * (run1 + run2);
  // The light around it ends for good 44 pixels out, so it never reaches the border of its window, where it would be cut off in a straight line.
  float out1 = saturate(1 - sd / 44), halo = out1 * out1 * out1 * (0.30 + 0.16 * light + 0.26 * loud) * (0.6 + 0.4 * glow);
  float4 o = lerp(float4(warm * halo, halo * 0.8), float4(saturate(col), 1), inside);
  // Lens: a clear drop on the left, as thick as a marble; colours split at its edge.
  float lr = lens.z;
  if (lr > 1) {
    float2 q = p - lens.xy; float r = length(q), le = lr - r, li = saturate(le + 0.5), round1 = pow(saturate(1 - le / (lr * 0.62)), 1.7); float2 n = q / max(r, 0.01);
    float2 m = lens.xy + q * (1 - 1.15 * round1); float k = round1 * 9;
    float3 through = float3(see(m - n * k).r, see(m).g, see(m + n * k).b), mid = lerp(see(p), o.rgb, inside);
    // Seen through its edge the body comes out turned round: a second, bent look at the body's colour.
    float bend = saturate(-box(m - c, h, R) / 6 + 0.5); through = lerp(through, lerp(warm, cream, 0.3), bend * 0.24);
    float3 g = lerp(mid, through, saturate(round1 * 1.5)); g = lerp(g, warm, 0.08 * (1 - round1)); g = lerp(g, cream, lerp(0.12, 0.02, dk));
    float ang = atan2(q.y, q.x), sweep = t * 0.5; float w1 = pow(0.5 + 0.5 * cos(ang - 0.9 + 0.5 * sin(sweep)), 6), w2 = pow(0.5 + 0.5 * cos(ang + 2.2 + 0.5 * cos(sweep)), 6), band = line1(le - lr * 0.13, lr * 0.10);
    g = lerp(g, amber, 0.55 * band * w1); g = lerp(g, cream, 0.70 * band * w2); g += line1(le - lr * 0.26, lr * 0.06) * (w1 + w2) * 0.45;
    g = lerp(g, lerp(amber, sun, 0.5 + 0.5 * q.y / lr), 0.80 * line1(le - 1.7, 1.5)); g += line1(length(q - float2(-lr * 0.18, -lr * 0.56)) / lr * 10, 2.6) * 0.38 + line1(le - 7, 2.6) * (0.12 + 0.35 * (w1 + w2)) + (0.03 + 0.14 * loud) * (1 - round1);
    float out2 = saturate(1 + le / 44), lh = out2 * out2 * out2 * (0.16 + 0.14 * light + 0.30 * loud);
    float3 above = o.rgb + lerp(amber, sun, 0.5 + 0.5 * n.y) * lh * (1 - o.a); float oa = o.a + lh * 0.8 * (1 - o.a); o = lerp(float4(above, oa), float4(saturate(g), 1), li);
  }
  return saturate(o) * live.w;
}";
  static readonly PixelShader shader = Load();
  static PixelShader Load() {
    IntPtr code, err; var s = Encoding.ASCII.GetBytes(Code);
    if (D3DCompile(s, (IntPtr)s.Length, null, IntPtr.Zero, IntPtr.Zero, "main", "ps_3_0", 1 << 15, 0, out code, out err) < 0) throw new Exception("Shader: " + (err == IntPtr.Zero ? "?" : Encoding.ASCII.GetString(Bytes(err))));
    var p = new PixelShader { ShaderRenderMode = ShaderRenderMode.HardwareOnly }; p.SetStreamSource(new System.IO.MemoryStream(Bytes(code))); return p;
  }
  public static readonly DependencyProperty BackProperty = RegisterPixelShaderSamplerProperty("Back", typeof(GlassEffect), 0);
  public static readonly DependencyProperty SizeProperty = DependencyProperty.Register("Size", typeof(System.Windows.Media.Media3D.Point4D), typeof(GlassEffect), new UIPropertyMetadata(PixelShaderConstantCallback(0)));
  public static readonly DependencyProperty ShapeProperty = DependencyProperty.Register("Shape", typeof(System.Windows.Media.Media3D.Point4D), typeof(GlassEffect), new UIPropertyMetadata(PixelShaderConstantCallback(1)));
  public static readonly DependencyProperty LiveProperty = DependencyProperty.Register("Live", typeof(System.Windows.Media.Media3D.Point4D), typeof(GlassEffect), new UIPropertyMetadata(PixelShaderConstantCallback(2)));
  public System.Windows.Media.Media3D.Point4D Size { set { SetValue(SizeProperty, value); } } public System.Windows.Media.Media3D.Point4D Shape { set { SetValue(ShapeProperty, value); } } public System.Windows.Media.Media3D.Point4D Live { set { SetValue(LiveProperty, value); } }
  public static readonly DependencyProperty LensProperty = DependencyProperty.Register("Lens", typeof(System.Windows.Media.Media3D.Point4D), typeof(GlassEffect), new UIPropertyMetadata(PixelShaderConstantCallback(3)));
  public System.Windows.Media.Media3D.Point4D Lens { set { SetValue(LensProperty, value); } }
  public GlassEffect() { PixelShader = shader; UpdateShaderValue(BackProperty); UpdateShaderValue(SizeProperty); UpdateShaderValue(ShapeProperty); UpdateShaderValue(LiveProperty); UpdateShaderValue(LensProperty); }
}
public class Glass {
  [DllImport("user32.dll")] static extern bool SetWindowDisplayAffinity(IntPtr h, uint a);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r); struct R { public int L, T, Rr, B; }
  [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h); [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr d);
  [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr d); [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr d); [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr d, IntPtr o); [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
  [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr d, int x, int y, int w, int h, IntPtr s, int sx, int sy, int op);
  [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr d, ref BI b, uint u, out IntPtr bits, IntPtr s, uint o);
  [StructLayout(LayoutKind.Sequential)] struct BI { public int size, w, h; public short planes, bits; public int comp, img, x, y, used, imp, pad; }
  readonly GlassEffect fx; readonly Rectangle pane; readonly Window win; readonly System.Diagnostics.Stopwatch clock = System.Diagnostics.Stopwatch.StartNew();
  WriteableBitmap pic; IntPtr hwnd, mem, bmp, bits, old; int pw, ph; long seen = -999; double w = 26, h = 9, lr = 4, vr,  vw, vh, loud, light = 0.2; bool hidden;
  public double ToW = 200, ToH = 60, Loud, Light = 0.4, Y = 60, Round = 40, LensR = 0; public bool Leaving, Dark; public FrameworkElement Content; double shade;
  public Glass(Window window, Rectangle rect) { win = window; pane = rect; fx = new GlassEffect(); pane.Effect = fx; }
  // Left out of screen copies, or the glass would see itself. Where Windows cannot do that, one picture from before it appears is used.
  public void Start(string test, bool still) { hwnd = new WindowInteropHelper(win).Handle; if (test != "") { var i = new BitmapImage(new Uri(test)); pane.Fill = new ImageBrush(i) { Stretch = Stretch.Fill }; var f = new FormatConvertedBitmap(i, PixelFormats.Bgr32, null, 0); var a = new byte[f.PixelWidth * f.PixelHeight * 4]; f.CopyPixels(a, f.PixelWidth * 4, 0); var g = GCHandle.Alloc(a, GCHandleType.Pinned); Judge(g.AddrOfPinnedObject(), f.PixelWidth, f.PixelHeight); g.Free(); } else { hidden = !still && SetWindowDisplayAffinity(hwnd, 0x11); Look(); } shade = Dark ? 1 : 0; CompositionTarget.Rendering += Frame; }
  public void Stop() { CompositionTarget.Rendering -= Frame; if (mem != IntPtr.Zero) { SelectObject(mem, old); DeleteObject(bmp); DeleteDC(mem); mem = IntPtr.Zero; } }
  // Is it dark behind the glass? Looks at some 300 points under it; changes its mind only when it is clearly the other way.
  void Judge(IntPtr p, int iw, int ih) {
    double sum = 0, k = win.Width > 0 ? iw / win.Width : 1; for (int y = 0; y < 10; y++) for (int x = 0; x < 30; x++) { int px = (int)(iw / 2.0 + (x - 14.5) / 15 * ToW * k), py = (int)((Y + (y - 4.5) / 5 * ToH) * k); px = Math.Max(0, Math.Min(iw - 1, px)); py = Math.Max(0, Math.Min(ih - 1, py)); int v = Marshal.ReadInt32(p, (py * iw + px) * 4); sum += (v >> 16 & 255) * .30 + (v >> 8 & 255) * .59 + (v & 255) * .11; }
    sum /= 300 * 255.0; if (sum < .42) Dark = true; else if (sum > .50) Dark = false;
  }
  void Look() {
    R r; if (!GetWindowRect(hwnd, out r)) return; int nw = r.Rr - r.L, nh = r.B - r.T; if (nw < 8 || nh < 8) return; IntPtr dc = GetDC(IntPtr.Zero);
    if (nw != pw || nh != ph) {
      if (mem != IntPtr.Zero) { SelectObject(mem, old); DeleteObject(bmp); DeleteDC(mem); }
      pw = nw; ph = nh; mem = CreateCompatibleDC(dc); var b = new BI { size = 40, w = pw, h = -ph, planes = 1, bits = 32 }; bmp = CreateDIBSection(dc, ref b, 0, out bits, IntPtr.Zero, 0); old = SelectObject(mem, bmp);
      pic = new WriteableBitmap(pw, ph, 96, 96, PixelFormats.Bgr32, null); pane.Fill = new ImageBrush(pic) { Stretch = Stretch.Fill };
    }
    if (BitBlt(mem, 0, 0, pw, ph, dc, r.L, r.T, 0x00CC0020)) { pic.WritePixels(new Int32Rect(0, 0, pw, ph), bits, pw * ph * 4, pw * 4); Judge(bits, pw, ph); }
    ReleaseDC(IntPtr.Zero, dc);
  }
  double last; static System.Windows.Media.Media3D.Point4D P(double a, double b, double c, double d) { return new System.Windows.Media.Media3D.Point4D(a, b, c, d); }
  void Frame(object s, EventArgs a) {
    double t = clock.Elapsed.TotalSeconds, dt = Math.Min(0.04, t - last); if (dt < 0.012) return; last = t;
    if (hidden && t * 1000 - seen > 50) { seen = (long)(t * 1000); Look(); }
    // Springs: width and height swing separately, so it wobbles like a drop.
    double tw = Leaving ? 22 : ToW, th = Leaving ? 5 : ToH, k = Leaving ? 260 : 170;
    for (int i = 0; i < 4; i++) { double q = dt / 4; vw += ((tw - w) * k - vw * (Leaving ? 30 : 13)) * q; w += vw * q; vh += ((th - h) * k * 0.8 - vh * (Leaving ? 28 : 10)) * q; h += vh * q; }
    loud += (Loud - loud) * Math.Min(1, dt * 14); light += (Light - light) * Math.Min(1, dt * 5);
    double lt = Leaving ? 0 : LensR; for (int i = 0; i < 4; i++) { double q = dt / 4; vr += ((lt - lr) * 210 - vr * (Leaving ? 28 : 11)) * q; lr += vr * q; }
    double hw = Math.Max(4, w), hh = Math.Max(3, h + 2 * loud), all = Leaving ? Math.Max(0, Math.Min(1, (hh - 6) / 14)) : Math.Min(1, t * 7), cx = pane.ActualWidth / 2;
    shade += ((Dark ? 1 : 0) - shade) * Math.Min(1, dt * 7); fx.Size = P(pane.ActualWidth, pane.ActualHeight, shade, 0); fx.Shape = P(cx, Y, hw, hh); fx.Live = P(t, loud, light, all); fx.Lens = P(cx - hw + ToH * 0.92 * hw / Math.Max(ToW, 1), Y, LensR > 0 ? Math.Max(0, lr + 6 * loud) : 0, Round);
    if (Content != null) Content.Opacity = Math.Max(0, Math.Min(1, 1 - (Math.Abs(tw - w) / tw + Math.Abs(th - h) / th) * 1.4)) * (Leaving ? 0 : 1);
  }
}
