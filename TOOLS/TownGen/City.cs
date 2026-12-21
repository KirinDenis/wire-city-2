// ============================================================================
//  City - step 3 of lesson 2D: a town at its real size, for an aeroplane
//  to fly down its streets.
//
//  THE PLAN. A grid of blocks, five across and four deep. A block is 21
//  bays by 34 (63 m by 102 m): two Fibonacci numbers, so its sides are in
//  the golden ratio. The streets between are 30 m from wall to wall - an
//  aeroplane of 10 m span goes down one with room on both sides.
//
//  THE HEIGHTS. Every building's floors are a Fibonacci number. The towers
//  stand in the block at the golden cut of the grid - 0.382 of the way
//  across and down, not the middle - and every block a step further from
//  it is a Fibonacci step lower: 34 and 21 floors, then 13, 8, 5, 3, and
//  cottages at the edge. The skyline climbs to one peak off the middle,
//  the way a city grows round its centre and the way a picture puts its
//  subject on a third.
//
//  THE BLOCKS. A city block is built round its edge - houses wall to wall
//  along the streets, a green yard inside - each house its own height
//  and its own facade, shops on the ground floor under awnings.
//
//  THE PROPORTIONS. A bay is 3 m - a window's width - and a floor is 3 m:
//  every wall is a whole number of bays, so no corner cuts a window.
//
//  THE PICTURES are 12 m by 12 m of facade - four bays, four floors.
// ============================================================================
static class City
{
    const double Bay = 3;           // a window's width, and a floor's height
    const double Pic = 12;          // a facade's picture: four bays, four floors
    const double Seg = 24;          // a wall in pieces this wide at most: an
                                    // affine picture bends less on a small one
    const int PerRow = 8;           // ...and this many floors high
    const int NX = 5;               // blocks across
    const int NZ = 4;               // blocks deep
    const int BW = 21;              // a block's bays across...
    const int BD = 34;              // ...and deep: 21 x 34, the golden rectangle
    const double Street = 30;       // wall to wall
    const double Deep = 12;         // a house along the street is 4 bays deep
    const double PX = BW * Bay + Street;
    const double PZ = BD * Bay + Street;
    const double Edge = 15;         // the road round the outside of the town
    static readonly int[] Fib = { 34, 21, 13, 8, 5, 3, 2, 1 };

    public static string[] Materials()
    {
        return new[]
        {
            Mtl.Map("Brick", 0.73, 0.36, 0.24, "BRICK.BMP"),
            Mtl.Map("Cream", 0.91, 0.84, 0.69, "CREAM.BMP"),
            Mtl.Map("Yellow", 0.88, 0.72, 0.33, "YELLOW.BMP"),
            Mtl.Map("Glass", 0.27, 0.55, 0.59, "GLASS.BMP"),
            Mtl.Map("Mint", 0.61, 0.77, 0.66, "MINT.BMP"),
            Mtl.Map("Peach", 0.89, 0.59, 0.44, "PEACH.BMP"),
            Mtl.Map("Shop", 0.20, 0.16, 0.14, "SHOP.BMP"),
            Mtl.Map("Tiles", 0.69, 0.28, 0.17, "TILES.BMP"),
            Mtl.Kd("Roof", 0.74, 0.74, 0.72),
            Mtl.Kd("Road", 0.31, 0.32, 0.35),
            Mtl.Kd("Walk", 0.80, 0.78, 0.73),
            Mtl.Kd("Grass", 0.45, 0.66, 0.31),
            Mtl.Kd("Leaves", 0.27, 0.53, 0.22),
            Mtl.Kd("White", 0.94, 0.93, 0.89),
            Mtl.Kd("Dark", 0.19, 0.22, 0.29),
        };
    }

    // The faces a building's walls look to: the street sides get shops'
    // awnings. Front is +z, then left (-x), back (-z), right (+x).
    const int Front = 1;
    const int Left = 2;
    const int Back = 4;
    const int Right = 8;

    // ---------------------------------------------------------------------
    public static void Build(Model m, Random rnd)
    {
        int pi = (int)(NX * 0.382);     // the block at the golden cut
        int pj = (int)(NZ * 0.382);
        double w = NX * PX - Street;
        double d = NZ * PZ - Street;
        m.Begin("roads");
        Flat(m, "Road", -w / 2 - Edge, -d / 2 - Edge, w / 2 + Edge, d / 2 + Edge, 0);
        bool works = false;
        for (int j = 0; j < NZ; j++)
        {
            for (int i = 0; i < NX; i++)
            {
                double x0 = -w / 2 + i * PX;
                double z0 = -d / 2 + j * PZ;
                int k = Math.Abs(i - pi) + Math.Abs(j - pj);
                m.Begin("block");
                Flat(m, "Walk", x0 - 4, z0 - 4, x0 + BW * Bay + 4, z0 + BD * Bay + 4, 0.1);
                if (k == 0)
                {
                    Towers(m, rnd, x0, z0);
                }
                else if (k <= 3)
                {
                    Perimeter(m, rnd, x0, z0, Fib[k + 1]);
                }
                else if (k == 4 && !works)
                {
                    Works(m, x0, z0);
                    works = true;
                }
                else if (k == 4)
                {
                    Park(m, rnd, x0, z0);
                }
                else
                {
                    Cottages(m, rnd, x0, z0);
                }
            }
        }
    }

    static string Facade(Random rnd, int floors)
    {
        string[] tall = { "Brick", "Glass", "Cream", "Peach" };
        string[] low = { "Brick", "Cream", "Yellow", "Mint", "Peach" };
        string[] from = floors >= 13 ? tall : low;
        return from[rnd.Next(from.Length)];
    }

    // One floor count a Fibonacci step either side of BASE, now and then.
    static int Near(Random rnd, int base_)
    {
        int i = Array.IndexOf(Fib, base_);
        int r = rnd.Next(6);
        if (r == 0 && i > 0)
        {
            return Fib[i - 1];
        }
        if (r == 1 && i + 1 < Fib.Length)
        {
            return Fib[i + 1];
        }
        return base_;
    }

    // ---- the middle: two towers on a plaza, a low row of shops ---------
    static void Towers(Model m, Random rnd, double x0, double z0)
    {
        double x1 = x0 + BW * Bay;
        double z1 = z0 + BD * Bay;
        m.Begin("tower");
        Building(m, rnd, x0 + 3, z0 + 6, x0 + 3 + 8 * Bay, z0 + 6 + 13 * Bay, 34, rnd.Next(2) == 0 ? "Glass" : "Brick", Left | Back);
        m.Begin("tower");
        Building(m, rnd, x1 - 3 - 8 * Bay, z0 + 51, x1 - 3, z0 + 51 + 8 * Bay, 21, "Cream", Right);
        m.Begin("shops");
        Building(m, rnd, x0, z1 - Deep, x1, z1, 3, "Peach", Front | Left | Right);
        m.Begin("plaza");
        foreach ((double x, double z) in new[] { (x0 + 8, z0 + 56), (x0 + 16, z0 + 64), (x0 + 8, z0 + 72), (x0 + 16, z0 + 80) })
        {
            Tree(m, x, z, 2.2);
        }
    }

    // ---- a city block: houses round its edge, a yard inside -------------
    static void Perimeter(Model m, Random rnd, double x0, double z0, int floors)
    {
        double x1 = x0 + BW * Bay;
        double z1 = z0 + BD * Bay;
        // the long sides, left and right, each two houses: 21 + 13 bays
        foreach (bool left in new[] { true, false })
        {
            double a = left ? x0 : x1 - Deep;
            double b = left ? x0 + Deep : x1;
            int side = left ? Left : Right;
            int cut = rnd.Next(2) == 0 ? 21 : 13;
            double zc = z0 + cut * Bay;
            m.Begin("house");
            Building(m, rnd, a, z0, b, zc, Near(rnd, floors), Facade(rnd, floors), side | Back);
            m.Begin("house");
            Building(m, rnd, a, zc, b, z1, Near(rnd, floors), Facade(rnd, floors), side | Front);
        }
        // the short sides, between them
        m.Begin("house");
        Building(m, rnd, x0 + Deep, z0, x1 - Deep, z0 + Deep, Near(rnd, floors), Facade(rnd, floors), Back);
        m.Begin("house");
        Building(m, rnd, x0 + Deep, z1 - Deep, x1 - Deep, z1, Near(rnd, floors), Facade(rnd, floors), Front);
        m.Begin("yard");
        Flat(m, "Grass", x0 + Deep, z0 + Deep, x1 - Deep, z1 - Deep, 0.2);
        Tree(m, (x0 + x1) / 2 - 6, (z0 + z1) / 2 - 10, 3);
        Tree(m, (x0 + x1) / 2 + 6, (z0 + z1) / 2 + 12, 3.4);
    }

    // ---- a park: grass, a square, trees ----------------------------------
    static void Park(Model m, Random rnd, double x0, double z0)
    {
        double x1 = x0 + BW * Bay;
        double z1 = z0 + BD * Bay;
        m.Begin("park");
        Flat(m, "Grass", x0, z0, x1, z1, 0.2);
        Flat(m, "Walk", x0 + 24, z0 + 24, x1 - 24, z1 - 24, 0.3);
        for (int i = 0; i < 12; i++)
        {
            double x = x0 + 5 + rnd.Next((int)(BW * Bay) - 10);
            double z = z0 + 5 + rnd.Next((int)(BD * Bay) - 10);
            if (x > x0 + 20 && x < x1 - 20 && z > z0 + 20 && z < z1 - 20)
            {
                continue;
            }
            Tree(m, x, z, 2.6 + rnd.Next(10) / 10.0);
        }
    }

    // ---- cottages, two rows looking out at the streets ---------------
    static void Cottages(Model m, Random rnd, double x0, double z0)
    {
        double x1 = x0 + BW * Bay;
        m.Begin("lawn");
        Flat(m, "Grass", x0, z0, x1, z0 + BD * Bay, 0.2);
        string[] walls = { "Cream", "Peach", "Mint", "Yellow" };
        for (int r = 0; r < 5; r++)
        {
            double z = z0 + 6 + r * 20;
            foreach (double x in new[] { x0 + 4, x1 - 4 - 3 * Bay })
            {
                m.Begin("cottage");
                Cottage(m, rnd, x, z, x + 3 * Bay, z + 3 * Bay, 1 + rnd.Next(2), walls[rnd.Next(walls.Length)]);
            }
            Tree(m, (x0 + x1) / 2, z + 5, 2.4 + rnd.Next(8) / 10.0);
        }
    }

    // ---- a building of flats over shops ------------------------------
    static void Building(Model m, Random rnd, double x0, double z0, double x1, double z1, int floors, string facade, int street)
    {
        bool shops = floors >= 3;
        int upper = 0;
        if (floors >= 13 && x1 - x0 >= 6 * Bay && z1 - z0 >= 6 * Bay)
        {
            upper = floors >= 21 ? 3 : 2;
        }
        int body = floors - upper;
        double h = body * Bay;
        Walls(m, facade, shops ? "Shop" : null, x0, z0, x1, z1, 0, body, street);
        if (floors >= 21)
        {
            Piers(m, x0, z0, x1, z1, h - 0.6);
        }
        Cornice(m, x0, z0, x1, z1, h);
        double top = h + 0.4;
        double ux0 = x0;
        double uz0 = z0;
        double ux1 = x1;
        double uz1 = z1;
        if (upper > 0)
        {
            ux0 += Bay;
            uz0 += Bay;
            ux1 -= Bay;
            uz1 -= Bay;
            Walls(m, facade, null, ux0, uz0, ux1, uz1, top, upper);
            Cornice(m, ux0, uz0, ux1, uz1, top + upper * Bay);
            top += upper * Bay + 0.4;
        }
        if (shops)
        {
            if ((street & Right) != 0)
            {
                Awning(m, x1, z0, x1, z1);
            }
            if ((street & Left) != 0)
            {
                Awning(m, x0, z1, x0, z0);
            }
            if ((street & Front) != 0)
            {
                Awning(m, x1, z1, x0, z1);
            }
            if ((street & Back) != 0)
            {
                Awning(m, x0, z0, x1, z0);
            }
        }
        // on the roof
        double cx = (ux0 + ux1) / 2;
        double cz = (uz0 + uz1) / 2;
        if (floors >= 21)
        {
            Solid(m, "White", "Roof", cx - 3, cz - 3, cx + 3, cz + 3, top, top + 3.5, false);
            Solid(m, "Dark", "Dark", cx - 0.3, cz - 0.3, cx + 0.3, cz + 0.3, top + 3.5, top + 18, false);
        }
        else if (floors >= 8)
        {
            Solid(m, "White", "Roof", ux0 + 1.5, cz - 2, ux0 + 5.5, cz + 2, top, top + 3, false);
            Shapes.Cylinder(m, ux1 - 3.2, cz, 1.7, top, top + 2.8, 6, "White", "Roof", false, 1, 1, 100);
        }
        else if (floors >= 3)
        {
            Solid(m, "White", "Roof", x0 + 1.5, z0 + 1.5, x0 + 5, z0 + 4.5, top, top + 2.6, false);
        }
    }

    // ---- the works: a brick hall of three saw teeth, two chimneys
    //      through its roof, two tanks in its yard -----------------------
    static void Works(Model m, double bx, double bz)
    {
        m.Begin("works");
        double x0 = bx + 6;
        double x1 = x0 + 48;
        double z0 = bz + 10;
        double z1 = z0 + 24;
        double h = 12;
        double th = 4.5;
        int teeth = 4;
        double step = (x1 - x0) / teeth;
        Wall(m, "Brick", x1, z1, x0, z1, 0, h, Pic, Pic, step);
        Wall(m, "Brick", x0, z1, x0, z0, 0, h, Pic, Pic, Seg);
        Wall(m, "Brick", x0, z0, x1, z0, 0, h, Pic, Pic, step);
        Wall(m, "Brick", x1, z0, x1, z1, 0, h, Pic, Pic, Seg);
        for (int i = 0; i < teeth; i++)
        {
            double xa = x0 + step * i;
            double xb = xa + step;
            m.Quad("Roof", new Vec3(xa, h, z1), new Vec3(xb, h + th, z1), new Vec3(xb, h + th, z0),
                new Vec3(xa, h, z0), null, null, new Vec3(-th, step, 0));
            m.Quad("Dark", new Vec3(xb, h, z0), new Vec3(xb, h + th, z0), new Vec3(xb, h + th, z1),
                new Vec3(xb, h, z1), null, null, new Vec3(1, 0, 0));
            foreach (double z in new[] { z0, z1 })
            {
                m.Face("Brick", new[] { new Vec3(xa, h, z), new Vec3(xb, h, z), new Vec3(xb, h + th, z) },
                    new[] { (xa - x0) / Pic, (xb - x0) / Pic, (xb - x0) / Pic },
                    new[] { h / Pic, h / Pic, (h + th) / Pic }, new Vec3(0, 0, z - (z0 + z1) / 2));
            }
        }
        Chimney(m, x1 - 5, z0 + 6, 2.2, 55);
        Chimney(m, x1 - 5, z0 + 16, 1.8, 42);
        Shapes.Cylinder(m, x0 + 10, z1 + 22, 7, 0, 14, 12, "White", "Roof", false, 1, 1, 100);
        Shapes.Cylinder(m, x0 + 28, z1 + 22, 7, 0, 14, 12, "White", "Roof", false, 1, 1, 100);
    }

    // A chimney of red brick (the roof tiles' picture: rows of courses) and
    // a white band near its top.
    static void Chimney(Model m, double cx, double cz, double r, double h)
    {
        Shapes.Cylinder(m, cx, cz, r, 0, h, 8, "Tiles", "Dark", true, 4, 4, 14);
        Shapes.Cylinder(m, cx, cz, r + 0.2, h - 6, h - 4, 8, "White", "White", false, 1, 1, 100);
    }

    static void Cottage(Model m, Random rnd, double x0, double z0, double x1, double z1, int floors, string facade)
    {
        double h = floors * Bay;
        double d = z1 - z0;
        double rh = d * 0.42;
        double zm = (z0 + z1) / 2;
        const double e = 0.5;       // the eaves stand out this far
        Walls(m, facade, null, x0, z0, x1, z1, 0, floors);
        foreach (double x in new[] { x0, x1 })
        {
            m.Face(facade, new[] { new Vec3(x, h, z0), new Vec3(x, h, z1), new Vec3(x, h + rh, zm) },
                new[] { 0.0, d / Pic, d / 2 / Pic }, new[] { h / Pic, h / Pic, (h + rh) / Pic },
                new Vec3(x - (x0 + x1) / 2, 0, 0));
        }
        double drop = e * rh / (d / 2);
        double slope = Math.Sqrt(rh * rh + d * d / 4) + Math.Sqrt(e * e + drop * drop);
        foreach (double z in new[] { z0, z1 })
        {
            double zo = z < zm ? z - e : z + e;
            m.Quad("Tiles", new Vec3(x0 - e, h - drop, zo), new Vec3(x1 + e, h - drop, zo),
                new Vec3(x1 + e, h + rh, zm), new Vec3(x0 - e, h + rh, zm),
                new[] { 0.0, (x1 - x0 + 2 * e) / 4, (x1 - x0 + 2 * e) / 4, 0.0 },
                new[] { 0.0, 0.0, slope / 4, slope / 4 }, new Vec3(0, 1, z - zm));
        }
        if (rnd.Next(3) > 0)
        {
            double cx = x0 + (x1 - x0) * (rnd.Next(2) == 0 ? 0.25 : 0.75);
            double cz = zm - d / 5;
            TexBox(m, "Tiles", "Dark", cx - 0.45, cz - 0.45, cx + 0.45, cz + 0.45, h, h + rh + 1.0, 4);
        }
    }

    // A tree: a trunk of three sides and a crown of ten triangles - five
    // up to a point, five down to one. Every crown is the same shape made
    // bigger or smaller, so all of them share the same ten normals.
    static void Tree(Model m, double cx, double cz, double r)
    {
        const int sides = 5;
        double mid = 1.2 + 1.5 * r;
        Vec3 top = new Vec3(cx, mid + 1.3 * r, cz);
        Vec3 bottom = new Vec3(cx, mid - 0.8 * r, cz);
        for (int i = 0; i < 3; i++)
        {
            double a0 = 2 * Math.PI * i / 3;
            double a1 = 2 * Math.PI * (i + 1) / 3;
            Vec3 p0 = new Vec3(cx + 0.3 * Math.Cos(a0), 0, cz - 0.3 * Math.Sin(a0));
            Vec3 p1 = new Vec3(cx + 0.3 * Math.Cos(a1), 0, cz - 0.3 * Math.Sin(a1));
            Vec3 q1 = new Vec3(p1.X, bottom.Y + 0.3, p1.Z);
            Vec3 q0 = new Vec3(p0.X, bottom.Y + 0.3, p0.Z);
            m.Quad("Dark", p0, p1, q1, q0, null, null, new Vec3(Math.Cos((a0 + a1) / 2), 0, -Math.Sin((a0 + a1) / 2)));
        }
        for (int i = 0; i < sides; i++)
        {
            double a0 = 2 * Math.PI * i / sides;
            double a1 = 2 * Math.PI * (i + 1) / sides;
            double am = (a0 + a1) / 2;
            Vec3 p0 = new Vec3(cx + r * Math.Cos(a0), mid, cz - r * Math.Sin(a0));
            Vec3 p1 = new Vec3(cx + r * Math.Cos(a1), mid, cz - r * Math.Sin(a1));
            m.Face("Leaves", new[] { p0, p1, top }, null, null, new Vec3(Math.Cos(am), 0.5, -Math.Sin(am)));
            m.Face("Leaves", new[] { p0, p1, bottom }, null, null, new Vec3(Math.Cos(am), -0.5, -Math.Sin(am)));
        }
    }

    // ---- the parts the buildings are made of ------------------------
    static readonly Vec3 Up = new Vec3(0, 1, 0);

    // Four walls round a plan, in the order front (+z), left, back, right:
    // the shop row on the sides STREET names, and then the floors.
    static void Walls(Model m, string facade, string shop, double x0, double z0, double x1, double z1, double y0, int floors,
        int street = 15)
    {
        double[][] sides =
        {
            new[] { x1, z1, x0, z1 },
            new[] { x0, z1, x0, z0 },
            new[] { x0, z0, x1, z0 },
            new[] { x1, z0, x1, z1 },
        };
        for (int i = 0; i < 4; i++)
        {
            double[] s = sides[i];
            int f = 0;
            if (shop != null && (street & (1 << i)) != 0)
            {
                Wall(m, shop, s[0], s[1], s[2], s[3], y0, y0 + Bay, Pic, Bay, 2 * Seg);
                f = 1;
            }
            while (f < floors)
            {
                int g = Math.Min(floors, f + PerRow);
                WallRow(m, facade, s, y0, f, g);
                f = g;
            }
        }
    }

    static void WallRow(Model m, string facade, double[] s, double y0, int f, int g)
    {
        double len = Math.Sqrt((s[2] - s[0]) * (s[2] - s[0]) + (s[3] - s[1]) * (s[3] - s[1]));
        int ns = Math.Max(1, (int)Math.Ceiling(len / Seg - 0.01));
        Vec3 outward = new Vec3(s[3] - s[1], 0, -(s[2] - s[0]));
        for (int i = 0; i < ns; i++)
        {
            double t0 = (double)i / ns;
            double t1 = (double)(i + 1) / ns;
            double h0 = f * Bay;
            double h1 = g * Bay;
            m.Quad(facade, Along(s, t0, y0 + h0), Along(s, t1, y0 + h0), Along(s, t1, y0 + h1), Along(s, t0, y0 + h1),
                new[] { t0 * len / Pic, t1 * len / Pic, t1 * len / Pic, t0 * len / Pic },
                new[] { h0 / Pic, h0 / Pic, h1 / Pic, h1 / Pic }, outward);
        }
    }

    // One row of wall from A to B, Y0 to Y1, its picture every TU metres
    // across and TV up, cut into pieces SEG wide at most.
    static void Wall(Model m, string mat, double ax, double az, double bx, double bz, double y0, double y1,
        double tu, double tv, double seg)
    {
        double[] s = { ax, az, bx, bz };
        double len = Math.Sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        int ns = Math.Max(1, (int)Math.Ceiling(len / seg - 0.01));
        Vec3 outward = new Vec3(bz - az, 0, -(bx - ax));
        for (int i = 0; i < ns; i++)
        {
            double t0 = (double)i / ns;
            double t1 = (double)(i + 1) / ns;
            m.Quad(mat, Along(s, t0, y0), Along(s, t1, y0), Along(s, t1, y1), Along(s, t0, y1),
                new[] { t0 * len / tu, t1 * len / tu, t1 * len / tu, t0 * len / tu },
                new[] { 0.0, 0.0, (y1 - y0) / tv, (y1 - y0) / tv }, outward);
        }
    }

    static Vec3 Along(double[] s, double t, double y)
    {
        return new Vec3(s[0] + (s[2] - s[0]) * t, y, s[1] + (s[3] - s[1]) * t);
    }

    // A box of plain colour: four sides, a lid if TOP is named, and an
    // underside if BOTTOM.
    static void Solid(Model m, string side, string top, double x0, double z0, double x1, double z1,
        double y0, double y1, bool bottom)
    {
        m.Quad(side, new Vec3(x1, y0, z1), new Vec3(x0, y0, z1), new Vec3(x0, y1, z1), new Vec3(x1, y1, z1), null, null, new Vec3(0, 0, 1));
        m.Quad(side, new Vec3(x0, y0, z1), new Vec3(x0, y0, z0), new Vec3(x0, y1, z0), new Vec3(x0, y1, z1), null, null, new Vec3(-1, 0, 0));
        m.Quad(side, new Vec3(x0, y0, z0), new Vec3(x1, y0, z0), new Vec3(x1, y1, z0), new Vec3(x0, y1, z0), null, null, new Vec3(0, 0, -1));
        m.Quad(side, new Vec3(x1, y0, z0), new Vec3(x1, y0, z1), new Vec3(x1, y1, z1), new Vec3(x1, y1, z0), null, null, new Vec3(1, 0, 0));
        if (top != null)
        {
            Flat(m, top, x0, z0, x1, z1, y1);
        }
        if (bottom)
        {
            m.Quad(side, new Vec3(x0, y0, z0), new Vec3(x1, y0, z0), new Vec3(x1, y0, z1), new Vec3(x0, y0, z1), null, null, new Vec3(0, -1, 0));
        }
    }

    // A box with a picture on its sides - a chimney - and a plain lid.
    static void TexBox(Model m, string mat, string lid, double x0, double z0, double x1, double z1,
        double y0, double y1, double t)
    {
        Wall(m, mat, x1, z1, x0, z1, y0, y1, t, t, 100);
        Wall(m, mat, x0, z1, x0, z0, y0, y1, t, t, 100);
        Wall(m, mat, x0, z0, x1, z0, y0, y1, t, t, 100);
        Wall(m, mat, x1, z0, x1, z1, y0, y1, t, t, 100);
        Flat(m, lid, x0, z0, x1, z1, y1);
    }

    // A flat face looking up.
    static void Flat(Model m, string mat, double x0, double z0, double x1, double z1, double y)
    {
        m.Quad(mat, new Vec3(x0, y, z0), new Vec3(x1, y, z0), new Vec3(x1, y, z1), new Vec3(x0, y, z1), null, null, Up);
    }

    // The white band round the top of a building, standing out 0.3 m: its
    // top is the roof.
    static void Cornice(Model m, double x0, double z0, double x1, double z1, double h)
    {
        Solid(m, "White", "Roof", x0 - 0.3, z0 - 0.3, x1 + 0.3, z1 + 0.3, h - 0.6, h + 0.4, false);
    }

    // White piers up the four corners, under the cornice.
    static void Piers(Model m, double x0, double z0, double x1, double z1, double h)
    {
        foreach (double x in new[] { x0, x1 })
        {
            foreach (double z in new[] { z0, z1 })
            {
                double ax = x == x0 ? x0 - 0.3 : x1 - 0.6;
                double az = z == z0 ? z0 - 0.3 : z1 - 0.6;
                Solid(m, "White", null, ax, az, ax + 0.9, az + 0.9, 0, h, false);
            }
        }
    }

    // An awning over the shops along the wall from A to B, the wall's
    // outside on the right going from A to B: striped, from the top of
    // the shop picture.
    static void Awning(Model m, double ax, double az, double bx, double bz)
    {
        double len = Math.Sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        double ox = (bz - az) / len;
        double oz = -(bx - ax) / len;
        double[] s = { ax, az, bx, bz };
        double inset = 1.0 / len;
        int ns = Math.Max(1, (int)Math.Ceiling((len - 2) / Seg - 0.01));
        for (int i = 0; i < ns; i++)
        {
            double t0 = inset + (1 - 2 * inset) * i / ns;
            double t1 = inset + (1 - 2 * inset) * (i + 1) / ns;
            Vec3 a = Along(s, t0, 2.9);
            Vec3 b = Along(s, t1, 2.9);
            Vec3 c = new Vec3(b.X + 1.6 * ox, 2.3, b.Z + 1.6 * oz);
            Vec3 d = new Vec3(a.X + 1.6 * ox, 2.3, a.Z + 1.6 * oz);
            m.Quad("Shop", a, b, c, d,
                new[] { t0 * len / Pic, t1 * len / Pic, t1 * len / Pic, t0 * len / Pic },
                new[] { 0.98, 0.98, 0.80, 0.80 }, new Vec3(ox, 1, oz));
        }
    }

    // A solar panel on a roof, tilted to the sun.
    static void Panel(Model m, double x0, double z0, double x1, double y)
    {
        m.Quad("Dark", new Vec3(x0, y + 0.3, z0 + 1.6), new Vec3(x1, y + 0.3, z0 + 1.6),
            new Vec3(x1, y + 1.1, z0), new Vec3(x0, y + 1.1, z0), null, null, new Vec3(0, 1, 1));
    }

    static Vec3 OnCircle(double r, int i, int n, double y)
    {
        return Polar(r, 2 * Math.PI * i / n, y);
    }

    static Vec3 Polar(double r, double a, double y)
    {
        return new Vec3(r * Math.Cos(a), y, -r * Math.Sin(a));
    }
}
