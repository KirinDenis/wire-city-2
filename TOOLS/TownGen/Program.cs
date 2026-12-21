// ============================================================================
//  TownGen - the models of lesson 2D: cottages, flats and works, built by
//  rule, written as Wavefront OBJ + MTL, with their pictures as 8-bit BMPs.
//
//      dotnet run --project TOOLS\TownGen -- LESSONS\L45
//      dotnet run --project TOOLS\TownGen -- LESSONS\L45 --seed 7
//
//  It writes:
//      HOUSE.OBJ  HOUSE.MTL     step 1: one cottage, plain colours (Kd)
//      HOUSES.OBJ HOUSES.MTL    step 2: a cottage with a wing and a chimney,
//                               flats with shops under them, and the works
//                               with its office, tanks and chimney - side by
//                               side on a lawn, plain colours
//      TOWN.OBJ   TOWN.MTL      step 3: nine city blocks on a grid of
//                               streets, with pictures on the walls and
//                               roofs: towers in the middle, blocks of
//                               flats round courtyards, the works, rows of
//                               cottages, a park; the seed picks which
//                               block is which, the floors and the roofs
//      PLASTER.BMP FLATS1.BMP FLATS2.BMP SHOP.BMP BRICK.BMP TILES1.BMP
//      TILES2.BMP STACK.BMP     the pictures: 64 x 64, all with ONE palette
//                               of 16 colours, so the town shares the DAC
//  Every model is metres, Y up, X to the right, Z towards the viewer. A
//  face goes round counter-clockwise seen from outside; its normal (vn) is
//  worked out from its corners and points out. Corners, picture points and
//  normals are each written once and named by number, as an OBJ should be.
//
//  THE PICTURES ARE COARSE ON PURPOSE. At 640 x 480 a building 200 m away
//  has a few pixels to a window; a picture of small things - bricks, thin
//  bars - shimmers as the town turns. So the shapes are big: a window
//  band a floor long, a shop front with a striped awning, a metre of roof
//  tile to a row. The detail is in the BUILDINGS - wings, chimneys through
//  roofs, stepped towers, tanks - not in the pixels.
//
//  A wall is cut into floors, and a long wall into pieces a few metres
//  wide: the DOS program maps its pictures AFFINE, and a smaller triangle
//  bends the picture less.
// ============================================================================
using System.Globalization;
using System.Text;

if (args.Length >= 3 && args[0] == "--cities")
{
    // the towns of the flight game's map: see CityGen.cs
    CityGen.Write(args[1], args[2], args.Length >= 5 && args[3] == "--seed" ? int.Parse(args[4], CultureInfo.InvariantCulture) : 45);
    return 0;
}
string outDir = ".";
int seed = 45;
for (int i = 0; i < args.Length; i++)
{
    if (args[i] == "--seed")
    {
        seed = int.Parse(args[++i], CultureInfo.InvariantCulture);
    }
    else
    {
        outDir = args[i];
    }
}
Directory.CreateDirectory(outDir);

// ---- step 1: one cottage -------------------------------------------------------
{
    Model m = new Model();
    m.Begin("cottage");
    Shapes.Gable(m, 10, 7, 3, "Walls", "Roof", false);
    m.Write(Path.Combine(outDir, "HOUSE.OBJ"), "HOUSE.MTL", new[]
    {
        "HOUSE.OBJ - lesson 2D, step 1: a cottage, made by TOOLS\\TownGen.",
        "A box of four walls and a roof of two slopes and two gables. Each",
        "corner names its normal - v//vn - the way its face looks, a unit",
        "long: the light comes from that.",
    });
    Mtl.Write(Path.Combine(outDir, "HOUSE.MTL"), new[]
    {
        Mtl.Kd("Walls", 0.88, 0.80, 0.62),
        Mtl.Kd("Roof", 0.70, 0.27, 0.17),
    });
}

// ---- step 2: three kinds of building, side by side ------------------------------
{
    Model m = new Model();
    m.Begin("lawn");
    Shapes.Ground(m, -50, 50, -26, 26, "Grass");
    m.Begin("cottage");
    m.Place(-37, -2, 0);
    Shapes.Cottage(m, 10, 7, "Walls", "Roof", true, true, false);
    m.Begin("flats");
    m.Place(-11, 0, 0);
    Shapes.Flats(m, 18, 10, 7, "Panel", "Shop", 6, false);
    m.Begin("works");
    m.Place(26, -2, 0);
    Shapes.Works(m, 24, 14, 3, new[] { (15.0, -4.0, 1.4, 26.0) }, new[] { (-7.0, -14.0, 3.5), (2.0, -14.0, 3.5) }, 8, false);
    m.Write(Path.Combine(outDir, "HOUSES.OBJ"), "HOUSES.MTL", new[]
    {
        "HOUSES.OBJ - lesson 2D, step 2: a cottage, a block of flats and the",
        "works, made by TOOLS\\TownGen. The cottage has a wing whose end is",
        "inside the house, and a chimney that goes in through the roof; the",
        "flats a lift room on the roof; the works a saw-tooth roof of glass,",
        "an office, two tanks and a chimney. None of it is a convex body: a",
        "face that looks our way can be behind another, and the back-face",
        "test of lesson 2C no longer says what is in front.",
    });
    Mtl.Write(Path.Combine(outDir, "HOUSES.MTL"), new[]
    {
        Mtl.Kd("Grass", 0.30, 0.48, 0.22),
        Mtl.Kd("Walls", 0.88, 0.80, 0.62),
        Mtl.Kd("Roof", 0.70, 0.27, 0.17),
        Mtl.Kd("Panel", 0.66, 0.66, 0.63),
        Mtl.Kd("Shop", 0.75, 0.24, 0.20),
        Mtl.Kd("Concrete", 0.52, 0.52, 0.50),
        Mtl.Kd("Brick", 0.60, 0.29, 0.20),
        Mtl.Kd("Glass", 0.38, 0.48, 0.58),
        Mtl.Kd("Stack", 0.55, 0.25, 0.18),
        Mtl.Kd("Soot", 0.12, 0.11, 0.10),
        Mtl.Kd("Metal", 0.74, 0.76, 0.78),
    });
}

// ---- step 3: the town ----------------------------------------------------------------
//  A town at its real size, its plan and its heights by the golden ratio:
//  see City.cs. The seed picks the facades, the roofs and the cottages.
{
    Random rnd = new Random(seed);
    Model m = new Model();
    City.Build(m, rnd);
    m.Write(Path.Combine(outDir, "TOWN.OBJ"), "TOWN.MTL", new[]
    {
        "TOWN.OBJ - lesson 2D, step 3: a town at its real size, made by TOOLS\\TownGen",
        "with seed " + seed.ToString(CultureInfo.InvariantCulture) + ". Blocks of 21 x 34 bays, the golden rectangle;",
        "floors are Fibonacci numbers, 34 at the golden cut down to 1 at the edge.",
        "The walls carry pictures; their u and v go past 1, and the picture",
        "repeats - one picture is four bays of four floors, the wall is that",
        "again and again. Corners are v/vt/vn; a face with no picture is v//vn.",
    });
    Mtl.Write(Path.Combine(outDir, "TOWN.MTL"), City.Materials());
    Pictures.WriteAll(outDir, new Random(seed));
    Bake.Write(outDir, "TOWN.OBJ", "TOWN.MTL", "TOWN.BIN");
}
return 0;

// ============================================================================
//  A point in space
// ============================================================================
struct Vec3
{
    public double X;
    public double Y;
    public double Z;

    public Vec3(double x, double y, double z)
    {
        X = x;
        Y = y;
        Z = z;
    }

    public static Vec3 operator -(Vec3 a, Vec3 b)
    {
        return new Vec3(a.X - b.X, a.Y - b.Y, a.Z - b.Z);
    }

    public static double Dot(Vec3 a, Vec3 b)
    {
        return a.X * b.X + a.Y * b.Y + a.Z * b.Z;
    }

    public double Length()
    {
        return Math.Sqrt(X * X + Y * Y + Z * Z);
    }

    // Turned round Y by 0, 90, 180 or 270 degrees.
    public Vec3 Turned(int degrees)
    {
        if (degrees == 90)
        {
            return new Vec3(Z, Y, -X);
        }
        if (degrees == 180)
        {
            return new Vec3(-X, Y, -Z);
        }
        if (degrees == 270)
        {
            return new Vec3(-Z, Y, X);
        }
        return this;
    }
}

// ============================================================================
//  The model: three tables and the faces that name them
// ============================================================================
sealed class Model
{
    private readonly List<string> points = new List<string>();
    private readonly Dictionary<string, int> pointIndex = new Dictionary<string, int>();
    private readonly List<string> uvs = new List<string>();
    private readonly Dictionary<string, int> uvIndex = new Dictionary<string, int>();
    private readonly List<string> normals = new List<string>();
    private readonly Dictionary<string, int> normalIndex = new Dictionary<string, int>();
    private readonly List<string> body = new List<string>();
    private readonly HashSet<string> materials = new HashSet<string>();
    private string material;
    private double placeX;
    private double placeZ;
    private int turn;
    private double partX;
    private double partZ;
    private int partTurn;
    private int faces;
    private int triangles;

    public void Begin(string name)
    {
        body.Add("o " + name);
        material = null;
        placeX = 0;
        placeZ = 0;
        turn = 0;
        Whole();
    }

    // Where the building stands, and its turn round Y: 0, 90, 180 or 270.
    public void Place(double x, double z, int degrees)
    {
        placeX = x;
        placeZ = z;
        turn = ((degrees % 360) + 360) % 360;
    }

    // A part of the building - a wing - placed and turned inside it.
    public void Part(double x, double z, int degrees)
    {
        partX = x;
        partZ = z;
        partTurn = ((degrees % 360) + 360) % 360;
    }

    public void Whole()
    {
        partX = 0;
        partZ = 0;
        partTurn = 0;
    }

    private Vec3 World(Vec3 p)
    {
        Vec3 a = p.Turned(partTurn);
        a = new Vec3(a.X + partX, a.Y, a.Z + partZ);
        Vec3 b = a.Turned(turn);
        return new Vec3(b.X + placeX, b.Y, b.Z + placeZ);
    }

    // The normal of a flat polygon from all its corners (Newell's sum): it
    // holds when three corners in a row lie on one edge.
    private static Vec3 Newell(Vec3[] w)
    {
        double x = 0;
        double y = 0;
        double z = 0;
        for (int i = 0; i < w.Length; i++)
        {
            Vec3 a = w[i];
            Vec3 b = w[(i + 1) % w.Length];
            x += (a.Y - b.Y) * (a.Z + b.Z);
            y += (a.Z - b.Z) * (a.X + b.X);
            z += (a.X - b.X) * (a.Y + b.Y);
        }
        return new Vec3(x, y, z);
    }

    // A face of any number of corners, flat. OUTWARD says roughly which way
    // its front looks; the corners are put the right way round for it. U
    // and V may be null: a face with no picture.
    public void Face(string mat, Vec3[] corners, double[] u, double[] v, Vec3 outward)
    {
        Vec3[] w = new Vec3[corners.Length];
        for (int i = 0; i < corners.Length; i++)
        {
            w[i] = World(corners[i]);
        }
        Vec3 o = World(outward) - World(new Vec3(0, 0, 0));
        Vec3 nrm = Newell(w);
        int[] order = new int[corners.Length];
        for (int i = 0; i < order.Length; i++)
        {
            order[i] = i;
        }
        if (Vec3.Dot(nrm, o) < 0)
        {
            Array.Reverse(order);
            nrm = new Vec3(-nrm.X, -nrm.Y, -nrm.Z);
        }
        double len = nrm.Length();
        int ni = Normal(nrm.X / len, nrm.Y / len, nrm.Z / len);
        if (mat != material)
        {
            body.Add("usemtl " + mat);
            material = mat;
            materials.Add(mat);
        }
        StringBuilder line = new StringBuilder("f");
        foreach (int i in order)
        {
            int pi = Point(w[i]);
            line.Append(' ').Append(pi.ToString(CultureInfo.InvariantCulture)).Append('/');
            if (u != null)
            {
                line.Append(Uv(u[i], v[i]).ToString(CultureInfo.InvariantCulture));
            }
            line.Append('/').Append(ni.ToString(CultureInfo.InvariantCulture));
        }
        body.Add(line.ToString());
        faces++;
        triangles += corners.Length - 2;
    }

    public void Quad(string mat, Vec3 a, Vec3 b, Vec3 c, Vec3 d, double[] u, double[] v, Vec3 outward)
    {
        Face(mat, new[] { a, b, c, d }, u, v, outward);
    }

    private static string F(double x)
    {
        double r = Math.Round(x, 3);
        if (r == 0)
        {
            r = 0;
        }
        return r.ToString("0.000", CultureInfo.InvariantCulture);
    }

    private int Point(Vec3 p)
    {
        return Add(points, pointIndex, F(p.X) + " " + F(p.Y) + " " + F(p.Z));
    }

    private int Uv(double u, double v)
    {
        return Add(uvs, uvIndex, F(u) + " " + F(v));
    }

    private int Normal(double x, double y, double z)
    {
        return Add(normals, normalIndex, F(x) + " " + F(y) + " " + F(z));
    }

    private static int Add(List<string> list, Dictionary<string, int> index, string key)
    {
        int n;
        if (index.TryGetValue(key, out n))
        {
            return n;
        }
        list.Add(key);
        n = list.Count;
        index.Add(key, n);
        return n;
    }

    public void Write(string path, string mtlName, string[] about)
    {
        StringBuilder s = new StringBuilder();
        foreach (string a in about)
        {
            s.Append("# ").Append(a).Append("\r\n");
        }
        s.Append("# ").Append(points.Count).Append(" corners, ").Append(uvs.Count).Append(" picture points, ")
         .Append(normals.Count).Append(" normals, ").Append(faces).Append(" faces = ").Append(triangles)
         .Append(" triangles\r\n");
        s.Append("mtllib ").Append(mtlName).Append("\r\n");
        foreach (string p in points)
        {
            s.Append("v ").Append(p).Append("\r\n");
        }
        foreach (string t in uvs)
        {
            s.Append("vt ").Append(t).Append("\r\n");
        }
        foreach (string nm in normals)
        {
            s.Append("vn ").Append(nm).Append("\r\n");
        }
        foreach (string b in body)
        {
            s.Append(b).Append("\r\n");
        }
        File.WriteAllText(path, s.ToString(), Encoding.ASCII);
        Console.WriteLine(Path.GetFileName(path) + ": " + points.Count + " v, " + uvs.Count + " vt, "
            + normals.Count + " vn, " + faces + " f = " + triangles + " triangles, "
            + materials.Count + " materials, " + new FileInfo(path).Length + " bytes");
    }
}

// ============================================================================
//  The buildings, by rule
// ============================================================================
static class Shapes
{
    // A wall from A to B (on the ground plan), FLOORS floors of FLOORH
    // metres from Y0, cut into pieces about SEG metres wide and rows of
    // PERROW floors - the picture repeats every TU metres across and TV
    // metres up, so a row needs no cut of its own for each floor. The
    // ground floor may be another material, a row by itself: the shops.
    public static void Wall(Model m, string mat, string ground, double ax, double az, double bx, double bz,
        double y0, double floorH, int floors, int perRow, double seg, double tu, double tv, bool pictures)
    {
        double len = Math.Sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        int ns = Math.Max(1, (int)Math.Round(len / seg));
        Vec3 outward = new Vec3(bz - az, 0, -(bx - ax));
        List<double> levels = new List<double> { y0 };
        int f = 0;
        bool shops = ground != null && floors > 1;
        if (shops)
        {
            f = 1;
            levels.Add(y0 + floorH);
        }
        while (f < floors)
        {
            f = Math.Min(floors, f + perRow);
            levels.Add(y0 + f * floorH);
        }
        for (int j = 0; j + 1 < levels.Count; j++)
        {
            double h0 = levels[j];
            double h1 = levels[j + 1];
            string rowMat = j == 0 && shops ? ground : mat;
            for (int i = 0; i < ns; i++)
            {
                double s0 = len * i / ns;
                double s1 = len * (i + 1) / ns;
                double[] u = null;
                double[] v = null;
                if (pictures)
                {
                    u = new[] { s0 / tu, s1 / tu, s1 / tu, s0 / tu };
                    v = new[] { (h0 - y0) / tv, (h0 - y0) / tv, (h1 - y0) / tv, (h1 - y0) / tv };
                }
                m.Quad(rowMat, Along(ax, az, bx, bz, s0 / len, h0), Along(ax, az, bx, bz, s1 / len, h0),
                    Along(ax, az, bx, bz, s1 / len, h1), Along(ax, az, bx, bz, s0 / len, h1), u, v, outward);
            }
        }
    }

    private static Vec3 Along(double ax, double az, double bx, double bz, double t, double y)
    {
        return new Vec3(ax + (bx - ax) * t, y, az + (bz - az) * t);
    }

    // The four walls of a W x D plan, its middle at the origin, in the
    // order the Roof's rim goes round.
    private static double[][] Sides(double w, double d)
    {
        double x0 = -w / 2;
        double x1 = w / 2;
        double z0 = -d / 2;
        double z1 = d / 2;
        return new[]
        {
            new[] { x1, z1, x0, z1 },
            new[] { x0, z1, x0, z0 },
            new[] { x0, z0, x1, z0 },
            new[] { x1, z0, x1, z1 },
        };
    }

    public static void Box(Model m, string mat, string ground, double w, double d, double y0, double floorH,
        int floors, int perRow, double seg, double tu, double tv, bool pictures)
    {
        foreach (double[] e in Sides(w, d))
        {
            Wall(m, mat, ground, e[0], e[1], e[2], e[3], y0, floorH, floors, perRow, seg, tu, tv, pictures);
        }
    }

    // A flat roof: ONE face through every corner along the walls' tops, so
    // no corner of a wall sits in the middle of the roof's edge.
    public static void Roof(Model m, string mat, double w, double d, double y, double seg)
    {
        List<Vec3> rim = new List<Vec3>();
        foreach (double[] e in Sides(w, d))
        {
            double len = Math.Sqrt((e[2] - e[0]) * (e[2] - e[0]) + (e[3] - e[1]) * (e[3] - e[1]));
            int ns = Math.Max(1, (int)Math.Round(len / seg));
            for (int i = 0; i < ns; i++)
            {
                rim.Add(Along(e[0], e[1], e[2], e[3], (double)i / ns, y));
            }
        }
        m.Face(mat, rim.ToArray(), null, null, new Vec3(0, 1, 0));
    }

    // A house body: walls H high round W x D, and a ridge roof along X.
    public static void Gable(Model m, double w, double d, double h, string wallMat, string roofMat, bool pictures)
    {
        double rh = d * 0.38;
        double x0 = -w / 2;
        double x1 = w / 2;
        double z0 = -d / 2;
        double z1 = d / 2;
        Box(m, wallMat, null, w, d, 0, h, 1, 1, 100, 4, 3, pictures);
        // the gables: a triangle at each end, the wall's picture going on up
        foreach (double x in new[] { x0, x1 })
        {
            double[] u = null;
            double[] v = null;
            if (pictures)
            {
                u = new[] { z0 / 4, z1 / 4, 0.0 };
                v = new[] { h / 3, h / 3, (h + rh) / 3 };
            }
            m.Face(wallMat, new[] { new Vec3(x, h, z0), new Vec3(x, h, z1), new Vec3(x, h + rh, 0) },
                u, v, new Vec3(x, 0, 0));
        }
        // the two slopes: tiles a metre to a row, four metres to the picture
        double slope = Math.Sqrt(rh * rh + d * d / 4);
        foreach (double z in new[] { z0, z1 })
        {
            double[] u = null;
            double[] v = null;
            if (pictures)
            {
                u = new[] { x0 / 4, x1 / 4, x1 / 4, x0 / 4 };
                v = new[] { 0.0, 0.0, slope / 4, slope / 4 };
            }
            m.Quad(roofMat, new Vec3(x0, h, z), new Vec3(x1, h, z), new Vec3(x1, h + rh, 0),
                new Vec3(x0, h + rh, 0), u, v, new Vec3(0, 1, z));
        }
    }

    // A cottage: a house body 3 m to the eaves; perhaps a chimney that goes
    // in through the roof, and a wing across its front, its end inside the
    // house. Where they go into the house, nothing is cut: the depth hides
    // what is inside.
    public static void Cottage(Model m, double w, double d, string wallMat, string roofMat,
        bool chimney, bool wing, bool pictures)
    {
        Gable(m, w, d, 3, wallMat, roofMat, pictures);
        if (chimney)
        {
            double rh = d * 0.38;
            Block(m, "Stack", w / 4, -d / 5, 0.9, 0.9, 2.5, 3 + rh + 0.9, 4, 8, pictures);
        }
        if (wing)
        {
            double ww = d * 0.8;
            double wl = d * 1.1;
            m.Part(-w / 2 + ww / 2 + 0.6, d / 2 + wl / 2 - d * 0.45, 90);
            Gable(m, wl, ww, 3, wallMat, roofMat, pictures);
            m.Whole();
        }
    }

    // A box of four walls and a lid, standing at (CX, CZ): a chimney, a
    // lift room, a trunk.
    public static void Block(Model m, string mat, double cx, double cz, double w, double d, double y0, double y1,
        double tu, double tv, bool pictures)
    {
        m.Part(cx, cz, 0);
        Box(m, mat, null, w, d, y0, y1 - y0, 1, 1, 100, tu, tv, pictures);
        m.Face(mat == "Stack" ? "Soot" : "Concrete", new[]
        {
            new Vec3(-w / 2, y1, -d / 2), new Vec3(w / 2, y1, -d / 2),
            new Vec3(w / 2, y1, d / 2), new Vec3(-w / 2, y1, d / 2),
        }, null, null, new Vec3(0, 1, 0));
        m.Whole();
    }

    // A block of flats: 3 m a floor, the facade's picture every TU metres,
    // shops along the ground floor, a flat roof, a lift room and a water
    // tank on it.
    public static void Flats(Model m, double w, double d, int floors, string panelMat, string shopMat, double tu, bool pictures)
    {
        double h = floors * 3;
        Box(m, panelMat, shopMat, w, d, 0, 3, floors, 3, 8, tu, 3, pictures);
        Roof(m, "Concrete", w, d, h, 8);
        Block(m, "Concrete", -w / 5, 0, Math.Min(5, w / 3), Math.Min(4, d / 2), h - 0.5, h + 2.6, 1, 1, false);
        if (w >= 14)
        {
            Cylinder(m, w / 5, 0, 1.5, h - 0.5, h + 2.2, 8, "Metal", "Metal", false, 1, 1, 100);
        }
    }

    // A tower: floors of flats over shops, then fewer floors set back 2 m
    // from each wall, and the lift room on the top.
    public static void Tower(Model m, double w, double d, int floors, int upper, string panelMat, double tu, bool pictures)
    {
        double h = floors * 3;
        double h2 = h + upper * 3;
        Box(m, panelMat, "Shop", w, d, 0, 3, floors, 3, 8, tu, 3, pictures);
        Roof(m, "Concrete", w, d, h, 8);
        Box(m, panelMat, null, w - 4, d - 4, h - 0.5, 3, upper, 3, 8, tu, 3, pictures);
        Roof(m, "Concrete", w - 4, d - 4, h2 - 0.5, 8);
        Block(m, "Concrete", 0, 0, 4, 4, h2 - 1, h2 + 2.1, 1, 1, false);
    }

    // The works: a brick hall 8 m high with a saw-tooth roof - each tooth a
    // slope of concrete and a wall of glass - an office of two floors along
    // its front, OD metres deep, chimneys (x, z, radius, height) and tanks
    // (x, z, radius), all in the hall's own plan.
    public static void Works(Model m, double l, double w, int teeth, (double x, double z, double r, double h)[] stacks,
        (double x, double z, double r)[] tanks, double od, bool pictures)
    {
        double h = 8;
        double th = 3.2;
        double x0 = -l / 2;
        double x1 = l / 2;
        double z0 = -w / 2;
        double z1 = w / 2;
        double step = l / teeth;
        // the long walls cut where the teeth meet them, the ends whole: each
        // corner of a tooth is a corner of the wall under it
        Wall(m, "Brick", null, x1, z1, x0, z1, 0, h, 1, 1, step, 6, 8, pictures);
        Wall(m, "Brick", null, x1, z0, x1, z1, 0, h, 1, 1, 100, 6, 8, pictures);
        Wall(m, "Brick", null, x0, z0, x1, z0, 0, h, 1, 1, step, 6, 8, pictures);
        Wall(m, "Brick", null, x0, z1, x0, z0, 0, h, 1, 1, 100, 6, 8, pictures);
        for (int i = 0; i < teeth; i++)
        {
            double xa = x0 + step * i;
            double xb = xa + step;
            m.Quad("Concrete", new Vec3(xa, h, z1), new Vec3(xb, h + th, z1), new Vec3(xb, h + th, z0),
                new Vec3(xa, h, z0), null, null, new Vec3(-th, step, 0));
            m.Quad("Glass", new Vec3(xb, h, z0), new Vec3(xb, h + th, z0), new Vec3(xb, h + th, z1),
                new Vec3(xb, h, z1), null, null, new Vec3(1, 0, 0));
            foreach (double z in new[] { z0, z1 })
            {
                double[] u = null;
                double[] v = null;
                if (pictures)
                {
                    u = new[] { xa / 6, xb / 6, xb / 6 };
                    v = new[] { 1.0, 1.0, (h + th) / 8 };
                }
                m.Face("Brick", new[] { new Vec3(xa, h, z), new Vec3(xb, h, z), new Vec3(xb, h + th, z) },
                    u, v, new Vec3(0, 0, z));
            }
        }
        // the office: two floors of window bands along the front
        double ol = Math.Min(14, l / 2);
        m.Part(x0 + ol / 2 + 2, z1 + od / 2, 0);
        Box(m, pictures ? "Flats1" : "Panel", null, ol, od, 0, 3, 2, 2, 8, 6, 3, pictures);
        Roof(m, "Concrete", ol, od, 6, 8);
        m.Whole();
        foreach ((double x, double z, double r, double sh) in stacks)
        {
            Cylinder(m, x, z, r, 0, sh, 8, "Stack", "Soot", pictures, 4, 8, 8);
        }
        foreach ((double x, double z, double r) in tanks)
        {
            Cylinder(m, x, z, r, 0, 2.2 * r, 12, "Metal", "Metal", false, 1, 1, 100);
        }
    }

    // A round thing of SIDES flat sides - a chimney, a tank - cut into rows
    // ROWH metres high, and a lid of SIDES corners: one face, fanned.
    public static void Cylinder(Model m, double cx, double cz, double r, double y0, double y1, int sides,
        string mat, string topMat, bool pictures, double tu, double tv, double rowH)
    {
        int rows = Math.Max(1, (int)Math.Round((y1 - y0) / rowH));
        double side = 2 * r * Math.Sin(Math.PI / sides);
        Vec3[] top = new Vec3[sides];
        for (int i = 0; i < sides; i++)
        {
            double a0 = 2 * Math.PI * i / sides;
            double a1 = 2 * Math.PI * (i + 1) / sides;
            double ax = cx + r * Math.Cos(a0);
            double az = cz - r * Math.Sin(a0);
            double bx = cx + r * Math.Cos(a1);
            double bz = cz - r * Math.Sin(a1);
            Vec3 outward = new Vec3(Math.Cos((a0 + a1) / 2), 0, -Math.Sin((a0 + a1) / 2));
            for (int j = 0; j < rows; j++)
            {
                double h0 = y0 + (y1 - y0) * j / rows;
                double h1 = y0 + (y1 - y0) * (j + 1) / rows;
                double[] u = null;
                double[] v = null;
                if (pictures)
                {
                    u = new[] { i * side / tu, (i + 1) * side / tu, (i + 1) * side / tu, i * side / tu };
                    v = new[] { h0 / tv, h0 / tv, h1 / tv, h1 / tv };
                }
                m.Quad(mat, new Vec3(ax, h0, az), new Vec3(bx, h0, bz), new Vec3(bx, h1, bz),
                    new Vec3(ax, h1, az), u, v, outward);
            }
            top[i] = new Vec3(ax, y1, az);
        }
        m.Face(topMat, top, null, null, new Vec3(0, 1, 0));
    }

    // A tree: a trunk, and a crown of six sloping sides over a flat
    // underside - the old games' tree, a cone.
    public static void Tree(Model m, double cx, double cz, double r, double h)
    {
        m.Part(cx, cz, 0);
        Box(m, "Soot", null, 0.5, 0.5, 0, 1.8, 1, 1, 100, 1, 1, false);
        m.Whole();
        const int sides = 6;
        double y0 = 1.6;
        Vec3 apex = new Vec3(cx, h, cz);
        Vec3[] ring = new Vec3[sides];
        for (int i = 0; i < sides; i++)
        {
            double a0 = 2 * Math.PI * i / sides;
            double a1 = 2 * Math.PI * (i + 1) / sides;
            Vec3 p0 = new Vec3(cx + r * Math.Cos(a0), y0, cz - r * Math.Sin(a0));
            Vec3 p1 = new Vec3(cx + r * Math.Cos(a1), y0, cz - r * Math.Sin(a1));
            double am = (a0 + a1) / 2;
            m.Face("Leaves", new[] { p0, p1, apex }, null, null,
                new Vec3(Math.Cos(am) * (h - y0), r, -Math.Sin(am) * (h - y0)));
            ring[i] = p0;
        }
        m.Face("Leaves", ring, null, null, new Vec3(0, -1, 0));
    }

    // A piece of the ground: one face, looking up.
    public static void Ground(Model m, double x0, double x1, double z0, double z1, string mat)
    {
        m.Quad(mat, new Vec3(x0, 0, z0), new Vec3(x1, 0, z0), new Vec3(x1, 0, z1), new Vec3(x0, 0, z1),
            null, null, new Vec3(0, 1, 0));
    }
}

// ============================================================================
//  The MTL file
// ============================================================================
static class Mtl
{
    public static string Kd(string name, double r, double g, double b)
    {
        return "newmtl " + name + "\r\nKd " + F(r) + " " + F(g) + " " + F(b) + "\r\n";
    }

    public static string Map(string name, double r, double g, double b, string picture)
    {
        return Kd(name, r, g, b) + "map_Kd " + picture + "\r\n";
    }

    private static string F(double x)
    {
        return x.ToString("0.000", CultureInfo.InvariantCulture);
    }

    public static void Write(string path, string[] materials)
    {
        StringBuilder s = new StringBuilder();
        s.Append("# ").Append(Path.GetFileName(path)).Append(" - made by TOOLS\\TownGen: a name, its colour (Kd),\r\n");
        s.Append("# and for some a picture (map_Kd) the colour comes from instead.\r\n");
        foreach (string mat in materials)
        {
            s.Append("\r\n").Append(mat);
        }
        File.WriteAllText(path, s.ToString(), Encoding.ASCII);
    }
}
