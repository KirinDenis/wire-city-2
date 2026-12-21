// ============================================================================
//  Mesh - corners and faces, and the three shapes an aeroplane is made of:
//  a body (rings along its length), a flying surface (a wing, a tailplane, a
//  fin: an aerofoil from root to tip) and a disc (a radar dome).
//
//  Everything is built in the AEROPLANE's frame, in metres: x to the right
//  wing, y up, f forward. The OBJ wants Blender's way round - y up and the
//  nose towards -z - so a corner is written (x, y, -f).
//
//  WHICH WAY A FACE LOOKS. An OBJ face lists its corners anticlockwise seen
//  from outside. Every face here is given with a point INSIDE the solid
//  next to it; if its normal points at that point, the corners are turned
//  round. No face is left to the order it happened to be built in.
// ============================================================================
using System.Globalization;
using System.Text;

sealed class Face
{
    public int[] Corners;
    public string Material;
}

sealed class Mesh
{
    public readonly List<double[]> V = new List<double[]>();
    public readonly List<Face> F = new List<Face>();
    readonly Dictionary<string, int> seen = new Dictionary<string, int>();

    // A corner in the aeroplane's frame -> its number, the same corner once.
    public int Corner(double x, double y, double f)
    {
        double[] p = { x, y, -f };
        string key = Math.Round(p[0], 3).ToString(CultureInfo.InvariantCulture) + " "
            + Math.Round(p[1], 3).ToString(CultureInfo.InvariantCulture) + " "
            + Math.Round(p[2], 3).ToString(CultureInfo.InvariantCulture);
        int i;
        if (seen.TryGetValue(key, out i))
        {
            return i;
        }
        V.Add(p);
        seen[key] = V.Count - 1;
        return V.Count - 1;
    }

    // A face; inside = a point within the solid, in the aeroplane's frame.
    // "Top" turns to "Belly" on a face that looks down: one paint above,
    // a paler one below, the way aeroplanes are painted.
    public void Add(List<int> corners, string material, double ix, double iy, double iff)
    {
        List<int> c = new List<int>();
        foreach (int k in corners)
        {
            if (c.Count == 0 || c[c.Count - 1] != k)
            {
                c.Add(k);
            }
        }
        while (c.Count > 1 && c[0] == c[c.Count - 1])
        {
            c.RemoveAt(c.Count - 1);
        }
        if (c.Count < 3)
        {
            return;
        }
        double[] n = Normal(c);
        double[] m = Middle(c);
        double[] inside = { ix, iy, -iff };
        double d = n[0] * (m[0] - inside[0]) + n[1] * (m[1] - inside[1]) + n[2] * (m[2] - inside[2]);
        if (d < 0)
        {
            c.Reverse();
            n[0] = -n[0];
            n[1] = -n[1];
            n[2] = -n[2];
        }
        double len = Math.Sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
        if (len < 1e-9)
        {
            return;
        }
        string mat = material;
        if (mat == "Top" && n[1] / len < -0.35)
        {
            mat = "Belly";
        }
        F.Add(new Face { Corners = c.ToArray(), Material = mat });
    }

    // Newell's normal: right for any flat polygon, whatever its corners.
    double[] Normal(List<int> c)
    {
        double nx = 0;
        double ny = 0;
        double nz = 0;
        for (int i = 0; i < c.Count; i++)
        {
            double[] a = V[c[i]];
            double[] b = V[c[(i + 1) % c.Count]];
            nx += (a[1] - b[1]) * (a[2] + b[2]);
            ny += (a[2] - b[2]) * (a[0] + b[0]);
            nz += (a[0] - b[0]) * (a[1] + b[1]);
        }
        return new[] { nx, ny, nz };
    }

    double[] Middle(List<int> c)
    {
        double[] m = new double[3];
        foreach (int k in c)
        {
            m[0] += V[k][0];
            m[1] += V[k][1];
            m[2] += V[k][2];
        }
        m[0] /= c.Count;
        m[1] /= c.Count;
        m[2] /= c.Count;
        return m;
    }

    // ---- A BODY: rings along f. Each station is { f, y of the middle, width,
    //  height }; a width of nought is a point - the nose or the tail. The
    //  ends that are rings are closed with a cap, which takes capFront or
    //  capBack for its paint. glassFrom: faces forward of this f are glass.
    public void Body(double x0, double[][] st, int sides, string material,
        string capFront, string capBack, double glassFrom = double.MaxValue)
    {
        List<int[]> rings = new List<int[]>();
        foreach (double[] s in st)
        {
            int[] r = new int[sides];
            for (int k = 0; k < sides; k++)
            {
                double a = 2 * Math.PI * k / sides;
                r[k] = Corner(x0 + s[2] / 2 * Math.Sin(a), s[1] + s[3] / 2 * Math.Cos(a), s[0]);
            }
            rings.Add(r);
        }
        for (int i = 0; i + 1 < st.Length; i++)
        {
            double fm = (st[i][0] + st[i + 1][0]) / 2;
            double ym = (st[i][1] + st[i + 1][1]) / 2;
            string mat = fm > glassFrom ? "Glass" : material;
            for (int k = 0; k < sides; k++)
            {
                int k2 = (k + 1) % sides;
                List<int> q = new List<int> { rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k] };
                Add(q, mat, x0, ym, fm);
            }
        }
        if (st[0][2] > 0 && capFront != null)
        {
            Add(new List<int>(rings[0]), capFront, x0, st[0][1], st[0][0] - 0.1);
        }
        int last = st.Length - 1;
        if (st[last][2] > 0 && capBack != null)
        {
            Add(new List<int>(rings[last]), capBack, x0, st[last][1], st[last][0] + 0.1);
        }
    }

    // ---- A FLYING SURFACE: an aerofoil of six points, from root to tip.
    //  le = the root's leading edge; span = how far the tip is, along
    //  (sx, sy) - (1, d) for a wing with its dihedral, (0, 1) for a fin;
    //  the tip's leading edge is sweep metres further back. t = thickness
    //  over chord. Both sides if mirror. The root's own cap is inside the
    //  body and is not drawn.
    static readonly double[] ChordAt = { 0, 0.25, 0.6, 1.0, 0.6, 0.25 };
    static readonly double[] ThickAt = { 0, 0.5, 0.36, 0, -0.30, -0.42 };

    public void Surface(double lx, double ly, double lf, double rootChord, double tipChord,
        double span, double sx, double sy, double sweep, double t, bool mirror, string material)
    {
        int sides = mirror ? 2 : 1;
        for (int side = 0; side < sides; side++)
        {
            double m = side == 0 ? 1 : -1;
            bool vertical = Math.Abs(sx) < 1e-9;
            int[][] sec = new int[2][];
            double[][] mid = new double[2][];
            for (int s = 0; s < 2; s++)
            {
                double chord = s == 0 ? rootChord : tipChord;
                double px = (lx + span * sx * s) * m;
                double py = ly + span * sy * s;
                double pf = lf - sweep * s;
                sec[s] = new int[6];
                for (int k = 0; k < 6; k++)
                {
                    double f = pf - ChordAt[k] * chord;
                    double th = ThickAt[k] * t * chord;
                    if (vertical)
                    {
                        sec[s][k] = Corner(px + th, py, f);
                    }
                    else
                    {
                        sec[s][k] = Corner(px, py + th, f);
                    }
                }
                mid[s] = new[] { px, py, pf - 0.4 * chord };
            }
            double[] mm = { (mid[0][0] + mid[1][0]) / 2, (mid[0][1] + mid[1][1]) / 2, (mid[0][2] + mid[1][2]) / 2 };
            for (int k = 0; k < 6; k++)
            {
                int k2 = (k + 1) % 6;
                List<int> q = new List<int> { sec[0][k], sec[0][k2], sec[1][k2], sec[1][k] };
                Add(q, material, mm[0], mm[1], mm[2]);
            }
            double[] tip = mid[1];
            double ox = vertical ? 0 : -0.05 * m;
            double oy = vertical ? -0.05 : 0;
            Add(new List<int>(sec[1]), material, tip[0] + ox, tip[1] + oy, tip[2]);
        }
    }

    // ---- A DISC lying flat: the radar's dome. Three rings, the middle one
    //  widest; the top paint above, the band round its edge.
    public void Disc(double cy, double cf, double r, double h, int sides, string top, string band, string under)
    {
        double[][] ring = { new[] { 0.82 * r, cy + h / 2 }, new[] { r, cy }, new[] { 0.82 * r, cy - h / 2 } };
        int[][] rr = new int[3][];
        for (int j = 0; j < 3; j++)
        {
            rr[j] = new int[sides];
            for (int k = 0; k < sides; k++)
            {
                double a = 2 * Math.PI * k / sides;
                rr[j][k] = Corner(ring[j][0] * Math.Cos(a), ring[j][1], cf + ring[j][0] * Math.Sin(a));
            }
        }
        Add(new List<int>(rr[0]), top, 0, cy, cf);
        Add(new List<int>(rr[2]), under, 0, cy, cf);
        for (int j = 0; j < 2; j++)
        {
            for (int k = 0; k < sides; k++)
            {
                int k2 = (k + 1) % sides;
                List<int> q = new List<int> { rr[j][k], rr[j][k2], rr[j + 1][k2], rr[j + 1][k] };
                Add(q, band, 0, cy, cf);
            }
        }
    }

    // ---- A BOX: a strut. Centre, and its sizes across, up and along.
    public void Box(double x, double y, double f, double w, double h, double l, string material)
    {
        int[] c = new int[8];
        for (int i = 0; i < 8; i++)
        {
            c[i] = Corner(x + ((i & 1) != 0 ? w : -w) / 2, y + ((i & 2) != 0 ? h : -h) / 2, f + ((i & 4) != 0 ? l : -l) / 2);
        }
        int[][] q = { new[] { 0, 1, 3, 2 }, new[] { 4, 5, 7, 6 }, new[] { 0, 1, 5, 4 }, new[] { 2, 3, 7, 6 }, new[] { 0, 2, 6, 4 }, new[] { 1, 3, 7, 5 } };
        foreach (int[] s in q)
        {
            Add(new List<int> { c[s[0]], c[s[1]], c[s[2]], c[s[3]] }, material, x, y, f);
        }
    }

    // ---- The OBJ and its MTL, the way Blender writes them.
    public void Write(string dir, string name, string title, Dictionary<string, double[]> paints)
    {
        CultureInfo ci = CultureInfo.InvariantCulture;
        StringBuilder o = new StringBuilder();
        o.Append("# " + title + "\r\n");
        o.Append("# Made by TOOLS\\PlaneGen. Metres; y up; the nose towards -z.\r\n");
        o.Append("mtllib " + name + ".MTL\r\n");
        o.Append("o " + name + "\r\n");
        foreach (double[] p in V)
        {
            o.Append("v " + p[0].ToString("0.000", ci) + " " + p[1].ToString("0.000", ci) + " " + p[2].ToString("0.000", ci) + "\r\n");
        }
        List<string> used = new List<string>();
        foreach (Face f in F)
        {
            if (!used.Contains(f.Material))
            {
                used.Add(f.Material);
            }
        }
        int tris = 0;
        foreach (string m in used)
        {
            o.Append("usemtl " + m + "\r\n");
            foreach (Face f in F)
            {
                if (f.Material != m)
                {
                    continue;
                }
                o.Append("f");
                foreach (int k in f.Corners)
                {
                    o.Append(" " + (k + 1).ToString(ci));
                }
                o.Append("\r\n");
                tris += f.Corners.Length - 2;
            }
        }
        File.WriteAllText(Path.Combine(dir, name + ".OBJ"), o.ToString());
        StringBuilder t = new StringBuilder();
        t.Append("# " + title + ": the paints\r\n");
        foreach (string m in used)
        {
            double[] c = paints[m];
            t.Append("newmtl " + m + "\r\n");
            t.Append("Kd " + c[0].ToString("0.000", ci) + " " + c[1].ToString("0.000", ci) + " " + c[2].ToString("0.000", ci) + "\r\n");
        }
        File.WriteAllText(Path.Combine(dir, name + ".MTL"), t.ToString());
        double[] lo = { double.MaxValue, double.MaxValue, double.MaxValue };
        double[] hi = { double.MinValue, double.MinValue, double.MinValue };
        foreach (double[] p in V)
        {
            for (int i = 0; i < 3; i++)
            {
                lo[i] = Math.Min(lo[i], p[i]);
                hi[i] = Math.Max(hi[i], p[i]);
            }
        }
        Console.WriteLine(name + ".OBJ: " + V.Count + " corners, " + F.Count + " faces, " + tris + " triangles, "
            + used.Count + " paints; span " + (hi[0] - lo[0]).ToString("0.0", ci) + " m, height "
            + (hi[1] - lo[1]).ToString("0.0", ci) + " m, length " + (hi[2] - lo[2]).ToString("0.0", ci) + " m");
    }
}
