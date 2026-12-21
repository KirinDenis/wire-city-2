// ============================================================================
//  CityGen - the towns of the Da Nang map for the flight game: CITIES.BIN.
//
//      dotnet run --project TOOLS\TownGen -- --cities LESSONS\L45\DANANG.MAP LESSONS\L45
//
//  HOW THE FLIGHT SIMULATORS OF THOSE YEARS DID A CITY, and how this does:
//
//  A LIBRARY, NOT A MODEL. A dozen kinds of building - a house, a row of
//  tube houses, blocks of four to thirteen floors, towers of 21 and 34, a
//  works with its chimney - each a few boxes and ten to forty triangles,
//  the detail in the picture on its walls, not in its shape. The town is a
//  LIST: which kind, where, turned which way, with which facade. Four
//  thousand buildings are eight bytes each.
//
//  ON THE GROUND, NOT ON A PLATE. Each building stands at the height of the
//  map under it, with a storey of wall below the ground for the slopes. No
//  slab under the town: the land is the land.
//
//  BY THE MAP'S SQUARES. The game draws its ground far square to near
//  square, and each square's buildings straight after that square: a hill
//  nearer the eye is drawn later, and hides them, with no test at all. So
//  the list is kept square by square, and the streets are laid on the
//  squares' edges - four blocks of 102.4 m to a square of 409.6 m, the
//  street 22.4 m wide on every edge - and no building straddles two.
//
//  WHERE THE MAP SAYS. The towns stand where they are: Da Nang's centre on
//  the west bank of the Han, An Hai across it, Hoa Khanh's works to the
//  west, Ngu Hanh Son to the south-east; villages on the flat land between.
//  Nothing on the sea, on a slope, or on the airfield.
//
//  THE HEIGHTS fall away from a centre in Fibonacci floors - 34 and 21 in
//  the middle, 13 and 8, then rows of four and three, then houses of two
//  and one: the skyline climbs to its towers the way a real one does.
// ============================================================================
using System.Text;

static class CityGen
{
    const double Unit = 0.4;            // the game's unit, in metres
    const int Node = 1024;              // a map square, in units
    const int Bias = 8192;
    const double Block = 102.4;         // four blocks to a square
    const double Built = 80;            // the built part of a block; the
    const double Margin = 11.2;         //  street is the rest, on its edges
    static readonly double[] Sun = Norm(new[] { 0.45, 0.80, -0.40 });

    // the pictures, in Pictures.ForCities' order
    const int PBrick = 0, PCream = 1, PYellow = 2, PGlass = 3, PMint = 4, PPeach = 5, PRow = 6, PTiles = 7;
    // the plain colours after the pictures' sixteen; then each picture's
    // average, for the far buildings
    const int CRoof = 16, CRoof2 = 17, CDark = 18, CWhite = 19, CAvg = 20;

    // the kinds of building
    const int House1 = 0, House2 = 1, Row3 = 2, Row4 = 3, Low4 = 4, Mid6 = 5, Mid8 = 6, Tall13 = 7,
        Tow21 = 8, Tow34 = 9, Works = 10, Store = 11;

    sealed class Tri
    {
        public int A, B, C;
        public int Kind;                // 0 a plain colour, 1 a picture, 2 the building's facade
        public int Mat;                 // the colour, or the picture
        public int[] Light = new int[4];    // for each of the four turns
        public int[] U = new int[3];
        public int[] V = new int[3];
    }

    sealed class Mesh
    {
        public List<int[]> V = new List<int[]>();
        public Dictionary<string, int> Index = new Dictionary<string, int>();
        public List<Tri> T = new List<Tri>();
        public double W, D, H;          // the footprint and the height, metres
        public int Far;                 // drawn no further than this, units
    }

    sealed class Place
    {
        public int X, Z, Y, Kind, Turn, Facade, Square;
    }

    // ---------------------------------------------------------------------
    public static void Write(string mapPath, string outDir, int seed)
    {
        byte[] map = File.ReadAllBytes(mapPath);
        Random rnd = new Random(seed);
        List<Mesh> kinds = Library();
        List<Place> places = new List<Place>();

        // the towns: centre (latitude, longitude), and four radii in metres -
        // towers, blocks, rows, houses - and whether it is a works town
        (string name, double lat, double lon, double r0, double r1, double r2, double r3, bool works)[] towns =
        {
            ("Da Nang", 16.0678, 108.2150, 600, 1300, 2000, 2600, false),
            ("An Hai", 16.0700, 108.2380, 0, 500, 1100, 1700, false),
            ("Hoa Khanh", 16.0720, 108.1500, 0, 0, 900, 1800, true),
            ("Ngu Hanh Son", 15.9950, 108.2450, 0, 300, 900, 1500, false),
        };
        foreach (var t in towns)
        {
            (double cx, double cz) = World(t.lat, t.lon);
            Town(map, rnd, places, cx, cz, t.r0, t.r1, t.r2, t.r3, t.works);
        }
        // villages on the flat land away from the towns
        int villages = 0;
        for (int tries = 0; tries < 4000 && villages < 9; tries++)
        {
            double x = rnd.Next(4, 60) * Node - Bias + 512;
            double z = rnd.Next(4, 60) * Node - Bias + 512;
            bool clear = true;
            foreach (var t in towns)
            {
                (double cx, double cz) = World(t.lat, t.lon);
                if (Math.Sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz)) * Unit < t.r3 + 1500)
                {
                    clear = false;
                }
            }
            if (!clear || !Buildable(map, x, z))
            {
                continue;
            }
            Town(map, rnd, places, x, z, 0, 0, 0, 300 + rnd.Next(250), false);
            villages++;
        }

        places.Sort((a, b) => a.Square != b.Square ? a.Square.CompareTo(b.Square) : a.X.CompareTo(b.X));
        int[] first = new int[4096];
        int[] count = new int[4096];
        for (int i = 0; i < places.Count; i++)
        {
            if (count[places[i].Square] == 0)
            {
                first[places[i].Square] = i;
            }
            count[places[i].Square]++;
        }

        // ---- the pictures, and their averages ----
        int[][] pal = Pictures.Colours;
        List<byte[]> pics = new List<byte[]>();
        List<int[]> avg = new List<int[]>();
        foreach (byte[] p in Pictures.ForCities(new Random(seed)))
        {
            pics.Add(Bake.Mips(p, pal));
            int r = 0, g = 0, b = 0;
            foreach (byte c in p)
            {
                r += pal[c][0];
                g += pal[c][1];
                b += pal[c][2];
            }
            avg.Add(new[] { r / p.Length, g / p.Length, b / p.Length });
        }
        List<int[]> colours = new List<int[]>();
        foreach (int[] c in pal)
        {
            colours.Add(c);
        }
        colours.Add(new[] { 158, 158, 152 });       // Roof
        colours.Add(new[] { 112, 104, 100 });       // Roof2: darker, for rows and works
        colours.Add(new[] { 48, 56, 74 });          // Dark
        colours.Add(new[] { 238, 236, 228 });       // White
        colours.AddRange(avg);

        int nv = 0;
        int nt = 0;
        foreach (Mesh m in kinds)
        {
            nv += m.V.Count;
            nt += m.T.Count;
        }
        string path = Path.Combine(outDir, "CITIES.BIN");
        using (FileStream f = File.Create(path))
        using (BinaryWriter w = new BinaryWriter(f))
        {
            w.Write(Encoding.ASCII.GetBytes("CITY"));
            w.Write((ushort)colours.Count);
            w.Write((ushort)pics.Count);
            w.Write((ushort)kinds.Count);
            w.Write((ushort)places.Count);
            w.Write((ushort)nv);
            w.Write((ushort)nt);
            foreach (int[] c in colours)
            {
                w.Write((byte)(c[0] >> 2));
                w.Write((byte)(c[1] >> 2));
                w.Write((byte)(c[2] >> 2));
            }
            int vf = 0;
            int tf = 0;
            foreach (Mesh m in kinds)
            {
                w.Write((ushort)m.V.Count);
                w.Write((ushort)m.T.Count);
                w.Write((ushort)vf);
                w.Write((ushort)tf);
                w.Write((ushort)Math.Round(Math.Sqrt(m.W * m.W + m.D * m.D + m.H * m.H) / 2 / Unit));
                w.Write((ushort)m.Far);
                vf += m.V.Count;
                tf += m.T.Count;
            }
            foreach (Mesh m in kinds)
            {
                foreach (int[] p in m.V)
                {
                    w.Write((short)p[0]);
                    w.Write((short)p[1]);
                    w.Write((short)p[2]);
                }
            }
            foreach (Mesh m in kinds)
            {
                foreach (Tri t in m.T)
                {
                    w.Write((ushort)t.A);
                    w.Write((ushort)t.B);
                    w.Write((ushort)t.C);
                    w.Write((byte)t.Kind);
                    w.Write((byte)t.Mat);
                    foreach (int l in t.Light)
                    {
                        w.Write((byte)l);
                    }
                    for (int k = 0; k < 3; k++)
                    {
                        w.Write((short)t.U[k]);
                        w.Write((short)t.V[k]);
                    }
                }
            }
            for (int s = 0; s < 4096; s++)
            {
                w.Write((ushort)first[s]);
                w.Write((ushort)count[s]);
            }
            foreach (Place p in places)
            {
                w.Write((short)p.X);
                w.Write((short)p.Z);
                w.Write((short)p.Y);
                w.Write((byte)p.Kind);
                w.Write((byte)(p.Turn | (p.Facade << 2)));
            }
            foreach (byte[] p in pics)
            {
                w.Write(p);
            }
        }
        int[] byKind = new int[kinds.Count];
        foreach (Place p in places)
        {
            byKind[p.Kind]++;
        }
        Console.WriteLine("CITIES.BIN: " + places.Count + " buildings (" + string.Join(" ", byKind) + "), "
            + kinds.Count + " kinds, " + nv + " corners, " + nt + " triangles in the library, "
            + new FileInfo(path).Length + " bytes");
    }

    // RealMap's sum: node (32, 32) is 16.08 N 108.20 E, a node 409.6 m.
    static (double, double) World(double lat, double lon)
    {
        double i = 32 + (lon - 108.20) * Math.Cos(16.08 * Math.PI / 180) * 111.32 / 0.4096;
        double j = 32 + (lat - 16.08) * 110.6 / 0.4096;
        return (i * Node - Bias, j * Node - Bias);
    }

    // The map's byte at node (i, j): i east, j north.
    static int H(byte[] map, int i, int j)
    {
        return map[(i & 63) * 64 + (j & 63)];
    }

    // A square the town may build on: land at all four corners, near flat,
    // and not the airfield.
    static bool Buildable(byte[] map, double x, double z)
    {
        if (x > 23300 && x < 25700 && z > 10800 && z < 18200)
        {
            return false;       // the airfield, and the start south of it
        }
        int i = (int)Math.Floor((x + Bias) / Node);
        int j = (int)Math.Floor((z + Bias) / Node);
        int a = H(map, i, j), b = H(map, i + 1, j), c = H(map, i + 1, j + 1), d = H(map, i, j + 1);
        int lo = Math.Min(Math.Min(a, b), Math.Min(c, d));
        int hi = Math.Max(Math.Max(a, b), Math.Max(c, d));
        return lo >= 1 && hi - lo <= 2 && hi <= 6;
    }

    // The ground's height at (x, z): the square's corners, blended.
    static int Ground(byte[] map, double x, double z)
    {
        double fx = (x + Bias) / Node;
        double fz = (z + Bias) / Node;
        int i = (int)Math.Floor(fx);
        int j = (int)Math.Floor(fz);
        double u = fx - i;
        double v = fz - j;
        double h = H(map, i, j) * (1 - u) * (1 - v) + H(map, i + 1, j) * u * (1 - v)
            + H(map, i + 1, j + 1) * u * v + H(map, i, j + 1) * (1 - u) * v;
        return (int)Math.Round(h * 16);
    }

    // ---- a town: every block within its last radius, by its distance ----
    static void Town(byte[] map, Random rnd, List<Place> places, double cx, double cz,
        double r0, double r1, double r2, double r3, bool works)
    {
        double bu = Block / Unit;           // a block, in units
        int reach = (int)Math.Ceiling(r3 / Block) + 1;
        // the block the centre is in
        int bi0 = (int)Math.Floor((cx + Bias) / bu);
        int bj0 = (int)Math.Floor((cz + Bias) / bu);
        bool worksBuilt = false;
        for (int bj = bj0 - reach; bj <= bj0 + reach; bj++)
        {
            for (int bi = bi0 - reach; bi <= bi0 + reach; bi++)
            {
                double x0 = bi * bu - Bias;             // the block's south-west corner, units
                double z0 = bj * bu - Bias;
                double mx = x0 + bu / 2;
                double mz = z0 + bu / 2;
                double d = Math.Sqrt((mx - cx) * (mx - cx) + (mz - cz) * (mz - cz)) * Unit;
                // a ragged edge: the further out, the more blocks left empty
                if (d > r3 || rnd.NextDouble() < Math.Pow(d / r3, 3) * 0.8)
                {
                    continue;
                }
                if (!Buildable(map, mx, mz))
                {
                    continue;
                }
                List<(int kind, double x, double z, int turn)> lots = new List<(int, double, double, int)>();
                if (works && !worksBuilt && d < 400)
                {
                    lots.Add((Works, 40, 40, 0));
                    worksBuilt = true;
                }
                else if (works && d < r2 * 0.6 && rnd.Next(3) > 0)
                {
                    lots.Add((Store, 26, 22, rnd.Next(2)));
                    lots.Add((Store, 54, 60, rnd.Next(2)));
                }
                else if (d < r0)
                {
                    // the towers, on the block's golden point, a lower one opposite;
                    // not every block has one - a skyline is a few peaks
                    int tower = d < r0 * 0.45 && rnd.Next(2) == 0 ? Tow34
                        : rnd.Next(5) < 2 ? Tow21 : rnd.Next(2) == 0 ? Tall13 : Mid8;
                    lots.Add((tower, Built * 0.382 + 4, Built * 0.618 - 4, 0));
                    lots.Add((rnd.Next(2) == 0 ? Mid8 : Tall13, Built * 0.80, Built * 0.20, rnd.Next(2)));
                    if (rnd.Next(2) == 0)
                    {
                        lots.Add((Low4, Built * 0.78, Built * 0.82, 0));
                    }
                }
                else if (d < r1)
                {
                    // blocks of flats with room between them
                    lots.Add((rnd.Next(2) == 0 ? Mid6 : Mid8, 22, 22, rnd.Next(2)));
                    lots.Add((rnd.Next(3) == 0 ? Mid8 : Low4, 60, 58, rnd.Next(2)));
                    lots.Add((Row4, 60, 12, 0));
                    if (rnd.Next(2) == 0)
                    {
                        lots.Add((Row4, 14, 64, 1));
                    }
                }
                else if (d < r2)
                {
                    // the street fronts: rows of tube houses facing out
                    lots.Add((rnd.Next(2) == 0 ? Row3 : Row4, 26, 9, 0));
                    lots.Add((Row3, 60, 71, 0));
                    lots.Add((rnd.Next(2) == 0 ? Row3 : Row4, 9, 50, 1));
                    if (rnd.Next(3) == 0)
                    {
                        lots.Add((Low4, 58, 34, rnd.Next(2)));
                    }
                }
                else
                {
                    // houses on their plots, not every plot taken
                    for (int k = 0; k < 4; k++)
                    {
                        if (rnd.Next(3) > 0)
                        {
                            double lx = 20 + (k % 2) * 40 + rnd.Next(-4, 5);
                            double lz = 20 + (k / 2) * 40 + rnd.Next(-4, 5);
                            lots.Add((rnd.Next(3) == 0 ? House2 : House1, lx, lz, rnd.Next(4)));
                        }
                    }
                }
                // the block turned over at random, east for west, north for
                // south, and a lot now and then left empty: the same few plans
                // no longer make rows across the town. A block in ten of the
                // town's is a square with nothing on it.
                bool flipX = rnd.Next(2) == 0;
                bool flipZ = rnd.Next(2) == 0;
                if (!works && d < r2 && rnd.Next(10) == 0)
                {
                    lots.Clear();
                }
                foreach (var lot in lots)
                {
                    if (lot.kind != Works && rnd.Next(8) == 0)
                    {
                        continue;
                    }
                    double lx = flipX ? Built - lot.x : lot.x;
                    double lz = flipZ ? Built - lot.z : lot.z;
                    double px = x0 + (Margin + lx) / Unit;
                    double pz = z0 + (Margin + lz) / Unit;
                    places.Add(new Place
                    {
                        X = Wrap(px),
                        Z = Wrap(pz),
                        Y = Ground(map, px, pz),
                        Kind = lot.kind,
                        Turn = lot.turn,
                        Facade = FacadeFor(rnd, lot.kind),
                        Square = ((int)Math.Floor((px + Bias) / Node) & 63) * 64 + ((int)Math.Floor((pz + Bias) / Node) & 63),
                    });
                }
            }
        }
    }

    static int Wrap(double x)
    {
        int v = (int)Math.Round(x);
        return (short)(v & 0xFFFF);
    }

    static int FacadeFor(Random rnd, int kind)
    {
        if (kind == Tow34)
        {
            return rnd.Next(3) == 0 ? PBrick : PGlass;
        }
        if (kind == Tow21 || kind == Tall13)
        {
            int[] f = { PGlass, PBrick, PCream, PPeach };
            return f[rnd.Next(f.Length)];
        }
        if (kind == House1 || kind == House2)
        {
            int[] f = { PCream, PPeach, PMint, PYellow };
            return f[rnd.Next(f.Length)];
        }
        int[] g = { PBrick, PCream, PYellow, PMint, PPeach };
        return g[rnd.Next(g.Length)];
    }

    // ---- the library -----------------------------------------------------
    static List<Mesh> Library()
    {
        List<Mesh> l = new List<Mesh>();
        l.Add(House(8, 10, 1));                                 // House1
        l.Add(House(9, 11, 2));                                 // House2
        l.Add(Box(24, 12, 3, 1, PRow, CRoof2, 3000));           // Row3
        l.Add(Box(24, 14, 4, 1, PRow, CRoof2, 3500));           // Row4
        l.Add(Box(24, 12, 4, 2, 0, CRoof, 4000));               // Low4
        l.Add(Box(30, 15, 6, 2, 0, CRoof, 5000));               // Mid6
        l.Add(Box(18, 18, 8, 2, 0, CRoof, 6000));               // Mid8
        l.Add(Box(24, 18, 13, 2, 0, CRoof, 9000));              // Tall13
        l.Add(Tower(21, 21, 21, 0, 14000));                     // Tow21
        l.Add(Tower(27, 27, 30, 4, 20000));                     // Tow34
        l.Add(WorksMesh());                                     // Works
        l.Add(Box(36, 24, 3, 1, PBrick, CRoof2, 5000, 3.0));    // Store: a warehouse
        return l;
    }

    // A box of FLOORS storeys, its walls a picture (kind 1) or the
    // building's own facade (kind 2), a flat roof.
    static Mesh Box(double w, double d, int floors, int kind, int pic, int roof, int far, double floorH = 3)
    {
        Mesh m = new Mesh { W = w, D = d, H = floors * floorH, Far = far };
        Walls(m, kind, pic, -w / 2, -d / 2, w / 2, d / 2, -3, floors * floorH);
        Lid(m, roof, -w / 2, -d / 2, w / 2, d / 2, floors * floorH);
        return m;
    }

    // A tower: FLOORS of the facade, then UPPER set back a bay all round,
    // a lift room, and a mast if it is the tallest kind.
    static Mesh Tower(double w, double d, int floors, int upper, int far)
    {
        double h = floors * 3;
        Mesh m = new Mesh { W = w, D = d, H = h + upper * 3, Far = far };
        Walls(m, 2, 0, -w / 2, -d / 2, w / 2, d / 2, -3, h);
        Lid(m, CRoof, -w / 2, -d / 2, w / 2, d / 2, h);
        double top = h;
        if (upper > 0)
        {
            Walls(m, 2, 0, -w / 2 + 3, -d / 2 + 3, w / 2 - 3, d / 2 - 3, h, h + upper * 3);
            Lid(m, CRoof, -w / 2 + 3, -d / 2 + 3, w / 2 - 3, d / 2 - 3, h + upper * 3);
            top = h + upper * 3;
            Solid(m, CDark, -0.4, -0.4, 0.4, 0.4, top, top + 16);
        }
        Solid(m, CWhite, -3, -3, 3, 3, top, top + 3.5);
        return m;
    }

    // A house: walls of the facade, a roof of tiles in two slopes, the
    // ridge along its length (z).
    static Mesh House(double w, double d, int floors)
    {
        double h = floors * 3;
        double rh = w * 0.42;
        Mesh m = new Mesh { W = w + 1, D = d + 1, H = h + rh, Far = 2000 };
        double x0 = -w / 2, x1 = w / 2, z0 = -d / 2, z1 = d / 2;
        Walls(m, 2, 0, x0, z0, x1, z1, -3, h);
        // the gables, the facade going on up
        foreach (double z in new[] { z0, z1 })
        {
            Face(m, 2, 0, new[] { P(x0, h, z), P(x1, h, z), P(0, h + rh, z) },
                new[] { 0.0, w / 12, w / 24 }, new[] { h / 12, h / 12, (h + rh) / 12 }, new[] { 0, 0, z });
        }
        const double e = 0.5;
        double drop = e * rh / (w / 2);
        double slope = Math.Sqrt(rh * rh + w * w / 4) + e;
        foreach (double x in new[] { x0, x1 })
        {
            double xo = x < 0 ? x - e : x + e;
            Face(m, 1, PTiles, new[] { P(xo, h - drop, z0 - e), P(xo, h - drop, z1 + e), P(0, h + rh, z1 + e), P(0, h + rh, z0 - e) },
                new[] { 0.0, (d + 2 * e) / 4, (d + 2 * e) / 4, 0.0 }, new[] { 0.0, 0.0, slope / 4, slope / 4 }, new[] { x, 1.0, 0 });
        }
        return m;
    }

    // The works: a brick hall, a darker roof, a chimney of brick courses
    // with a white band, tall enough to see from the airfield.
    static Mesh WorksMesh()
    {
        Mesh m = new Mesh { W = 48, D = 30, H = 55, Far = 16000 };
        Walls(m, 1, PBrick, -24, -15, 24, 15, -3, 12);
        Lid(m, CRoof2, -24, -15, 24, 15, 12);
        Cylinder(m, 1, PTiles, CDark, 16, -6, 2.5, 0, 55, 8);
        Cylinder(m, 0, CWhite, CWhite, 16, -6, 2.7, 46, 48.5, 8);
        return m;
    }

    // ---- the parts -----------------------------------------------------
    static double[] P(double x, double y, double z)
    {
        return new[] { x, y, z };
    }

    // Four walls round a plan from Y0 to Y1, in pieces 24 m at most each way:
    // the game maps its pictures affine, and a smaller piece bends less.
    static void Walls(Mesh m, int kind, int pic, double x0, double z0, double x1, double z1, double y0, double y1)
    {
        Wall(m, kind, pic, x0, z0, x1, z0, y0, y1, new[] { 0.0, 0, -1 });
        Wall(m, kind, pic, x1, z0, x1, z1, y0, y1, new[] { 1.0, 0, 0 });
        Wall(m, kind, pic, x1, z1, x0, z1, y0, y1, new[] { 0.0, 0, 1 });
        Wall(m, kind, pic, x0, z1, x0, z0, y0, y1, new[] { -1.0, 0, 0 });
    }

    static void Wall(Mesh m, int kind, int pic, double ax, double az, double bx, double bz, double y0, double y1, double[] outward)
    {
        double len = Math.Sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        int ns = Math.Max(1, (int)Math.Ceiling(len / 24 - 0.01));
        int nr = Math.Max(1, (int)Math.Ceiling((y1 - y0) / 24 - 0.01));
        for (int r = 0; r < nr; r++)
        {
            double h0 = y0 + (y1 - y0) * r / nr;
            double h1 = y0 + (y1 - y0) * (r + 1) / nr;
            for (int i = 0; i < ns; i++)
            {
                double t0 = (double)i / ns;
                double t1 = (double)(i + 1) / ns;
                double[] a = P(ax + (bx - ax) * t0, h0, az + (bz - az) * t0);
                double[] b = P(ax + (bx - ax) * t1, h0, az + (bz - az) * t1);
                double[] c = P(ax + (bx - ax) * t1, h1, az + (bz - az) * t1);
                double[] d = P(ax + (bx - ax) * t0, h1, az + (bz - az) * t0);
                double u0 = t0 * len / 12, u1 = t1 * len / 12;
                Face(m, kind, pic, new[] { a, b, c, d }, new[] { u0, u1, u1, u0 },
                    new[] { h0 / 12, h0 / 12, h1 / 12, h1 / 12 }, outward);
            }
        }
    }

    static void Lid(Mesh m, int colour, double x0, double z0, double x1, double z1, double y)
    {
        Face(m, 0, colour, new[] { P(x0, y, z0), P(x1, y, z0), P(x1, y, z1), P(x0, y, z1) }, null, null, new[] { 0.0, 1, 0 });
    }

    // A box of one colour, sides and lid: a mast, a lift room.
    static void Solid(Mesh m, int colour, double x0, double z0, double x1, double z1, double y0, double y1)
    {
        Face(m, 0, colour, new[] { P(x0, y0, z0), P(x1, y0, z0), P(x1, y1, z0), P(x0, y1, z0) }, null, null, new[] { 0.0, 0, -1 });
        Face(m, 0, colour, new[] { P(x1, y0, z0), P(x1, y0, z1), P(x1, y1, z1), P(x1, y1, z0) }, null, null, new[] { 1.0, 0, 0 });
        Face(m, 0, colour, new[] { P(x1, y0, z1), P(x0, y0, z1), P(x0, y1, z1), P(x1, y1, z1) }, null, null, new[] { 0.0, 0, 1 });
        Face(m, 0, colour, new[] { P(x0, y0, z1), P(x0, y0, z0), P(x0, y1, z0), P(x0, y1, z1) }, null, null, new[] { -1.0, 0, 0 });
        Lid(m, colour, x0, z0, x1, z1, y1);
    }

    static void Cylinder(Mesh m, int kind, int mat, int top, double cx, double cz, double r, double y0, double y1, int sides)
    {
        List<double[]> lid = new List<double[]>();
        int rows = Math.Max(1, (int)Math.Ceiling((y1 - y0) / 24 - 0.01));
        double side = 2 * r * Math.Sin(Math.PI / sides);
        for (int i = 0; i < sides; i++)
        {
            double a0 = 2 * Math.PI * i / sides;
            double a1 = 2 * Math.PI * (i + 1) / sides;
            double ax = cx + r * Math.Cos(a0), az = cz + r * Math.Sin(a0);
            double bx = cx + r * Math.Cos(a1), bz = cz + r * Math.Sin(a1);
            double[] o = { Math.Cos((a0 + a1) / 2), 0, Math.Sin((a0 + a1) / 2) };
            for (int k = 0; k < rows; k++)
            {
                double h0 = y0 + (y1 - y0) * k / rows;
                double h1 = y0 + (y1 - y0) * (k + 1) / rows;
                double[] u = kind == 0 ? null : new[] { i * side / 4, (i + 1) * side / 4, (i + 1) * side / 4, i * side / 4 };
                double[] v = kind == 0 ? null : new[] { h0 / 4, h0 / 4, h1 / 4, h1 / 4 };
                Face(m, kind, mat, new[] { P(ax, h0, az), P(bx, h0, bz), P(bx, h1, bz), P(ax, h1, az) }, u, v, o);
            }
            lid.Add(P(ax, y1, az));
        }
        Face(m, 0, top, lid.ToArray(), null, null, new[] { 0.0, 1, 0 });
    }

    // A flat face: its corners turned so their own (Newell) normal points
    // INTO the building - the order the game's filler takes as the front -
    // fanned into triangles, each with its light for the four turns.
    static void Face(Mesh m, int kind, int mat, double[][] pts, double[] u, double[] v, double[] outward)
    {
        int n = pts.Length;
        double nx = 0, ny = 0, nz = 0;
        for (int i = 0; i < n; i++)
        {
            double[] a = pts[i];
            double[] b = pts[(i + 1) % n];
            nx += (a[1] - b[1]) * (a[2] + b[2]);
            ny += (a[2] - b[2]) * (a[0] + b[0]);
            nz += (a[0] - b[0]) * (a[1] + b[1]);
        }
        int[] order = new int[n];
        for (int i = 0; i < n; i++)
        {
            order[i] = i;
        }
        if (nx * outward[0] + ny * outward[1] + nz * outward[2] > 0)
        {
            Array.Reverse(order);
        }
        else
        {
            nx = -nx;
            ny = -ny;
            nz = -nz;
        }
        double[] nrm = Norm(new[] { nx, ny, nz });     // outward, a unit long
        int[] light = new int[4];
        for (int t = 0; t < 4; t++)
        {
            double[] r = Turn(nrm, t);
            double c = r[0] * Sun[0] + r[1] * Sun[1] + r[2] * Sun[2];
            light[t] = Math.Clamp((int)Math.Round(3 * (0.25 + 0.75 * Math.Max(0, c))), 0, 3);
        }
        int[] idx = new int[n];
        for (int i = 0; i < n; i++)
        {
            idx[i] = Corner(m, pts[order[i]]);
        }
        for (int i = 1; i + 1 < n; i++)
        {
            int[] k = { 0, i, i + 1 };
            Tri t = new Tri { A = idx[k[0]], B = idx[k[1]], C = idx[k[2]], Kind = kind, Mat = mat, Light = light };
            for (int j = 0; j < 3; j++)
            {
                if (u != null)
                {
                    t.U[j] = (int)Math.Round(u[order[k[j]]] * 64 * 16);
                    t.V[j] = (int)Math.Round(v[order[k[j]]] * 64 * 16);
                }
            }
            m.T.Add(t);
        }
    }

    // The turn the game gives a building: 0..3 quarter turns, (x, z) going
    // to (z, -x) each time - the same sum as the game's.
    static double[] Turn(double[] p, int t)
    {
        double x = p[0], z = p[2];
        for (int i = 0; i < t; i++)
        {
            double nx = z;
            z = -x;
            x = nx;
        }
        return new[] { x, p[1], z };
    }

    static int Corner(Mesh m, double[] p)
    {
        int x = (int)Math.Round(p[0] / Unit);
        int y = (int)Math.Round(p[1] / Unit);
        int z = (int)Math.Round(p[2] / Unit);
        string key = x + "," + y + "," + z;
        int i;
        if (!m.Index.TryGetValue(key, out i))
        {
            i = m.V.Count;
            m.V.Add(new[] { x, y, z });
            m.Index.Add(key, i);
        }
        return i;
    }

    static double[] Norm(double[] a)
    {
        double l = Math.Sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
        return new[] { a[0] / l, a[1] / l, a[2] / l };
    }
}
