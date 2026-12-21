// ============================================================================
//  Bake - the town for the GAME: TOWN.OBJ, TOWN.MTL and the BMPs read back
//  and written as one binary file the flight program reads at a gulp.
//
//  The lesson's programs read the OBJ, a line at a time, because the lesson
//  is about the OBJ. A game does not parse text while the player waits: the
//  tools do the reading once, and the game gets the numbers in the shape it
//  draws them. That is TOWN.BIN:
//
//      "TOWN", corners (word), triangles (word), colours (word), pictures (word)
//      colours x 3 bytes      red, green, blue, 0..63: the DAC's own
//      corners x 3 words      x east, y up, z north, in the game's units
//                             (0.4 m), from the town's middle on the ground
//      triangles x 24 bytes   a, b, c (words, from nought); the colour -
//                             or the picture, if textured; 1 if textured;
//                             the light 0..3; a nought; then u, v of each
//                             corner (words) in sixteenths of a texel
//      pictures x 7680 bytes  each four times: 64 x 64, 32 x 32, 16 x 16,
//                             8 x 8, rows bottom first and 64 bytes apart,
//                             at 0, 4096, 6144, 7168; colour 0..15
//
//  THE SMALLER PICTURES ARE THE CURE FOR THE SHIMMER. A wall a kilometre
//  away is a few pixels high, and its picture's 64 rows of windows fall
//  between them: which texel lands on a pixel changes as the aeroplane
//  moves, and the wall boils. So each picture is also kept halved, and
//  halved again - each pixel the average of four, the nearest of the
//  sixteen colours - and the game takes the one whose texel is about a
//  pixel. Lance Williams called them MIP maps, "multum in parvo".
//
//  The colours: 0..15 are the pictures' sixteen, 16 on the materials' Kd,
//  in the MTL's order. The light is baked: a face's normal against the
//  sun, four steps; the game gives each colour four DAC registers.
// ============================================================================
using System.Globalization;
using System.Text;

static class Bake
{
    const double Unit = 0.4;            // the game's unit, in metres
    const int Levels = 4;
    // the sun: from the south-east, high
    static readonly double[] Sun = Norm(new[] { 0.45, 0.80, -0.40 });

    public static void Write(string dir, string obj, string mtl, string bin)
    {
        CultureInfo ci = CultureInfo.InvariantCulture;
        // ---- the MTL: names, Kd, pictures ----
        List<string> names = new List<string>();
        List<double[]> kd = new List<double[]>();
        List<string> maps = new List<string>();
        foreach (string raw in File.ReadAllLines(Path.Combine(dir, mtl)))
        {
            string[] w = raw.Trim().Split(' ', StringSplitOptions.RemoveEmptyEntries);
            if (w.Length == 0)
            {
                continue;
            }
            if (w[0] == "newmtl")
            {
                names.Add(w[1]);
                kd.Add(new[] { 0.5, 0.5, 0.5 });
                maps.Add(null);
            }
            else if (w[0] == "Kd")
            {
                kd[kd.Count - 1] = new[] { double.Parse(w[1], ci), double.Parse(w[2], ci), double.Parse(w[3], ci) };
            }
            else if (w[0] == "map_Kd")
            {
                maps[maps.Count - 1] = w[1];
            }
        }
        List<string> pics = new List<string>();
        foreach (string p in maps)
        {
            if (p != null && !pics.Contains(p))
            {
                pics.Add(p);
            }
        }
        // ---- the pictures: palette from the first, pixels, the small ones ----
        int[][] pal = null;
        List<byte[]> picData = new List<byte[]>();
        foreach (string p in pics)
        {
            int[][] pp;
            byte[] px = ReadBmp(Path.Combine(dir, p), out pp);
            if (pal == null)
            {
                pal = pp;
            }
            picData.Add(Mips(px, pal));
        }
        // ---- the OBJ ----
        List<int[]> v = new List<int[]>();
        List<double[]> vt = new List<double[]>();
        List<double[]> vn = new List<double[]>();
        List<byte> tris = new List<byte>();
        int nt = 0;
        int mat = -1;
        foreach (string raw in File.ReadAllLines(Path.Combine(dir, obj)))
        {
            string[] w = raw.Trim().Split(' ', StringSplitOptions.RemoveEmptyEntries);
            if (w.Length == 0)
            {
                continue;
            }
            if (w[0] == "v")
            {
                double x = double.Parse(w[1], ci);
                double y = double.Parse(w[2], ci);
                double z = double.Parse(w[3], ci);
                // the model's z comes towards the viewer: the game's z is north
                v.Add(new[] { (int)Math.Round(x / Unit), (int)Math.Round(y / Unit), (int)Math.Round(-z / Unit) });
            }
            else if (w[0] == "vt")
            {
                vt.Add(new[] { double.Parse(w[1], ci), double.Parse(w[2], ci) });
            }
            else if (w[0] == "vn")
            {
                vn.Add(new[] { double.Parse(w[1], ci), double.Parse(w[2], ci), -double.Parse(w[3], ci) });
            }
            else if (w[0] == "usemtl")
            {
                mat = names.IndexOf(w[1]);
            }
            else if (w[0] == "f")
            {
                int n = w.Length - 1;
                int[] cv = new int[n];
                int[] ct = new int[n];
                int[] cn = new int[n];
                for (int i = 0; i < n; i++)
                {
                    string[] s = w[i + 1].Split('/');
                    cv[i] = int.Parse(s[0], ci) - 1;
                    ct[i] = s.Length > 1 && s[1] != "" ? int.Parse(s[1], ci) - 1 : -1;
                    cn[i] = s.Length > 2 ? int.Parse(s[2], ci) - 1 : -1;
                }
                double[] nrm = cn[0] >= 0 ? vn[cn[0]] : new[] { 0.0, 1.0, 0.0 };
                double c = nrm[0] * Sun[0] + nrm[1] * Sun[1] + nrm[2] * Sun[2];
                int light = (int)Math.Round(3 * (0.25 + 0.75 * Math.Max(0, c)));
                light = Math.Clamp(light, 0, 3);
                bool tex = mat >= 0 && maps[mat] != null && ct[0] >= 0;
                int colour = tex ? pics.IndexOf(maps[mat]) : 16 + Math.Max(0, mat);
                for (int i = 1; i + 1 < n; i++)
                {
                    int[] k = { 0, i, i + 1 };
                    foreach (int j in k)
                    {
                        Word(tris, cv[j]);
                    }
                    tris.Add((byte)colour);
                    tris.Add((byte)(tex ? 1 : 0));
                    tris.Add((byte)light);
                    tris.Add(0);
                    Word(tris, 0);          // u and v start at 12: 24 bytes in all
                    foreach (int j in k)
                    {
                        double u = tex ? vt[ct[j]][0] : 0;
                        double vv = tex ? vt[ct[j]][1] : 0;
                        Word(tris, (int)Math.Round(u * 64 * 16));
                        Word(tris, (int)Math.Round(vv * 64 * 16));
                    }
                    nt++;
                }
            }
        }
        // ---- the file ----
        using (FileStream f = File.Create(Path.Combine(dir, bin)))
        using (BinaryWriter b = new BinaryWriter(f))
        {
            b.Write(Encoding.ASCII.GetBytes("TOWN"));
            b.Write((ushort)v.Count);
            b.Write((ushort)nt);
            b.Write((ushort)(16 + names.Count));
            b.Write((ushort)pics.Count);
            for (int i = 0; i < 16; i++)
            {
                int[] c = pal != null ? pal[i] : new[] { 128, 128, 128 };
                b.Write((byte)(c[0] >> 2));
                b.Write((byte)(c[1] >> 2));
                b.Write((byte)(c[2] >> 2));
            }
            foreach (double[] c in kd)
            {
                b.Write((byte)Math.Round(c[0] * 63));
                b.Write((byte)Math.Round(c[1] * 63));
                b.Write((byte)Math.Round(c[2] * 63));
            }
            foreach (int[] p in v)
            {
                b.Write((short)p[0]);
                b.Write((short)p[1]);
                b.Write((short)p[2]);
            }
            b.Write(tris.ToArray());
            foreach (byte[] p in picData)
            {
                b.Write(p);
            }
        }
        Console.WriteLine(bin + ": " + v.Count + " corners, " + nt + " triangles, " + (16 + names.Count)
            + " colours, " + pics.Count + " pictures, " + new FileInfo(Path.Combine(dir, bin)).Length + " bytes");
    }

    static void Word(List<byte> to, int x)
    {
        if (x < short.MinValue || x > short.MaxValue)
        {
            throw new InvalidOperationException("a number past a word: " + x);
        }
        to.Add((byte)(x & 255));
        to.Add((byte)((x >> 8) & 255));
    }

    static double[] Norm(double[] a)
    {
        double l = Math.Sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
        return new[] { a[0] / l, a[1] / l, a[2] / l };
    }

    // An 8-bit BMP of 64 x 64: its palette, and its pixels bottom row first.
    static byte[] ReadBmp(string path, out int[][] pal)
    {
        byte[] f = File.ReadAllBytes(path);
        int offset = BitConverter.ToInt32(f, 10);
        int colours = BitConverter.ToInt32(f, 46);
        pal = new int[16][];
        for (int i = 0; i < 16; i++)
        {
            pal[i] = i < colours ? new[] { (int)f[54 + i * 4 + 2], (int)f[54 + i * 4 + 1], (int)f[54 + i * 4] } : new[] { 0, 0, 0 };
        }
        byte[] px = new byte[64 * 64];
        Array.Copy(f, offset, px, 0, px.Length);
        return px;
    }

    // The picture and its three halvings, one after the other.
    public static byte[] Mips(byte[] px, int[][] pal)
    {
        List<byte> all = new List<byte>(px);
        byte[] cur = px;
        int size = 64;
        for (int l = 1; l < Levels; l++)
        {
            int half = size / 2;
            byte[] next = new byte[half * half];
            for (int y = 0; y < half; y++)
            {
                for (int x = 0; x < half; x++)
                {
                    int r = 0;
                    int g = 0;
                    int bl = 0;
                    for (int dy = 0; dy < 2; dy++)
                    {
                        for (int dx = 0; dx < 2; dx++)
                        {
                            int[] c = pal[cur[(2 * y + dy) * size + 2 * x + dx]];
                            r += c[0];
                            g += c[1];
                            bl += c[2];
                        }
                    }
                    next[y * half + x] = Nearest(pal, r / 4, g / 4, bl / 4);
                }
            }
            // stored 64 bytes a row whatever its size, so a row is always
            // v * 64 in the game: one shift, not a multiply
            for (int y = 0; y < half; y++)
            {
                for (int x = 0; x < 64; x++)
                {
                    all.Add(x < half ? next[y * half + x] : (byte)0);
                }
            }
            cur = next;
            size = half;
        }
        return all.ToArray();
    }

    public static byte Nearest(int[][] pal, int r, int g, int b)
    {
        int best = 0;
        int bestD = int.MaxValue;
        for (int i = 0; i < pal.Length; i++)
        {
            int dr = pal[i][0] - r;
            int dg = pal[i][1] - g;
            int db = pal[i][2] - b;
            int d = 3 * dr * dr + 4 * dg * dg + 2 * db * db;
            if (d < bestD)
            {
                bestD = d;
                best = i;
            }
        }
        return (byte)best;
    }
}
