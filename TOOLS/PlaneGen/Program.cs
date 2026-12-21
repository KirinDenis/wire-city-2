// ============================================================================
//  PlaneGen - the five aeroplanes of the flight's traffic, written as
//  Wavefront OBJ files with their MTLs: what lesson 2D's game reads.
//
//      dotnet run --project TOOLS\PlaneGen -- LESSONS\L45
//
//  FIGHTER, BOMBER, PICKET, TRANSPRT, TANKER - .OBJ and .MTL each, in the
//  folder named. They are made of the three shapes in Mesh.cs, at their real
//  size in metres, and written the way Blender exports: y up, the nose
//  towards -z. So an aeroplane made in Blender, exported as FIGHTER.OBJ with
//  its FIGHTER.MTL, flies in the game in this one's place.
//
//  The designs are this tool's own: no real aeroplane's drawings were used.
//  Each is the kind of aeroplane its name says, at the size the game's guns
//  already expect (RADT: half the span).
// ============================================================================
static class Program
{
    static readonly Dictionary<string, double[]> Glass = new Dictionary<string, double[]>
    {
        { "Glass", new[] { 0.10, 0.15, 0.24 } },
        { "Nozzle", new[] { 0.20, 0.19, 0.18 } },
        { "Intake", new[] { 0.12, 0.12, 0.13 } },
    };

    static Dictionary<string, double[]> Paints(double[] top, double[] belly, double[] engine)
    {
        Dictionary<string, double[]> p = new Dictionary<string, double[]>(Glass);
        p["Top"] = top;
        p["Belly"] = belly;
        p["Engine"] = engine;
        return p;
    }

    static int Main(string[] args)
    {
        string dir = args.Length > 0 ? args[0] : ".";
        Fighter().Write(dir, "FIGHTER", "A fighter: one engine, a swept wing, a bubble canopy",
            Paints(new[] { 0.44, 0.50, 0.57 }, new[] { 0.70, 0.74, 0.78 }, new[] { 0.30, 0.30, 0.32 }));
        Bomber().Write(dir, "BOMBER", "A bomber: two jets under a swept wing, a glazed nose",
            Paints(new[] { 0.36, 0.40, 0.31 }, new[] { 0.57, 0.60, 0.55 }, new[] { 0.30, 0.31, 0.30 }));
        Dictionary<string, double[]> pk = Paints(new[] { 0.70, 0.72, 0.75 }, new[] { 0.84, 0.85, 0.86 }, new[] { 0.33, 0.33, 0.36 });
        pk["Dome"] = new[] { 0.93, 0.93, 0.90 };
        pk["Band"] = new[] { 0.16, 0.16, 0.18 };
        Picket().Write(dir, "PICKET", "A radar picket: two turboprops and the radar's dome on struts", pk);
        Transport().Write(dir, "TRANSPRT", "A transport: four turboprops under a high wing",
            Paints(new[] { 0.37, 0.41, 0.29 }, new[] { 0.51, 0.55, 0.45 }, new[] { 0.29, 0.30, 0.27 }));
        Tanker().Write(dir, "TANKER", "A tanker: two big jets under a low swept wing, and the boom",
            Paints(new[] { 0.69, 0.71, 0.74 }, new[] { 0.80, 0.81, 0.83 }, new[] { 0.41, 0.42, 0.45 }));
        return 0;
    }

    //  The stations of a body: { f, y of its middle, width, height }, metres.
    static Mesh Fighter()
    {
        Mesh m = new Mesh();
        m.Body(0, new[]
        {
            new[] { 7.6, -0.05, 0, 0 },
            new[] { 6.6, -0.03, 0.50, 0.48 },
            new[] { 5.2, 0.02, 0.90, 0.88 },
            new[] { 3.7, 0.08, 1.25, 1.15 },
            new[] { 2.0, 0.10, 1.80, 1.30 },
            new[] { 0.2, 0.05, 2.30, 1.30 },
            new[] { -2.4, 0.00, 2.20, 1.25 },
            new[] { -5.0, 0.00, 1.55, 1.10 },
            new[] { -6.9, 0.00, 1.05, 0.95 },
        }, 10, "Top", null, "Nozzle");
        m.Body(0, new[]
        {
            new[] { 5.0, 0.42, 0, 0 },
            new[] { 4.2, 0.55, 0.62, 0.55 },
            new[] { 3.2, 0.66, 0.80, 0.78 },
            new[] { 2.0, 0.60, 0.74, 0.66 },
            new[] { 0.8, 0.45, 0, 0 },
        }, 10, "Glass", null, null);
        m.Surface(0.6, -0.10, 1.4, 4.4, 1.3, 4.7, 1, 0, 3.1, 0.05, true, "Top");
        m.Surface(0.4, 0.00, -4.4, 2.1, 0.8, 2.4, 1, -0.05, 1.5, 0.05, true, "Top");
        m.Surface(0, 0.50, -3.4, 2.9, 1.0, 2.6, 0, 1, 2.1, 0.06, false, "Top");
        return m;
    }

    static Mesh Bomber()
    {
        Mesh m = new Mesh();
        m.Body(0, new[]
        {
            new[] { 12.0, 0.20, 0, 0 },
            new[] { 11.1, 0.16, 1.10, 1.15 },
            new[] { 9.8, 0.10, 1.90, 2.05 },
            new[] { 7.8, 0.00, 2.45, 2.60 },
            new[] { 2.0, 0.00, 2.60, 2.80 },
            new[] { -4.0, 0.05, 2.45, 2.60 },
            new[] { -8.0, 0.25, 1.75, 1.95 },
            new[] { -10.6, 0.55, 0.95, 1.10 },
            new[] { -12.0, 0.75, 0, 0 },
        }, 10, "Top", null, null, 10.2);
        m.Body(0, new[]
        {
            new[] { 9.8, 1.00, 0, 0 },
            new[] { 8.9, 1.22, 1.50, 0.90 },
            new[] { 7.5, 1.30, 1.70, 0.90 },
            new[] { 6.4, 1.15, 0, 0 },
        }, 8, "Glass", null, null);
        m.Surface(1.0, 0.60, 3.0, 5.6, 2.2, 10.0, 1, 0.02, 5.0, 0.08, true, "Top");
        foreach (double x in new[] { 4.8, -4.8 })
        {
            m.Body(x, new[]
            {
                new[] { 3.9, -0.30, 1.15, 1.15 },
                new[] { 3.1, -0.30, 1.40, 1.40 },
                new[] { -1.4, -0.30, 1.30, 1.30 },
                new[] { -3.0, -0.30, 0.90, 0.90 },
            }, 10, "Engine", "Intake", "Nozzle");
        }
        m.Surface(0.4, 0.60, -8.6, 3.2, 1.4, 4.8, 1, 0.08, 2.4, 0.07, true, "Top");
        m.Surface(0, 1.00, -7.0, 4.5, 1.8, 4.6, 0, 1, 3.6, 0.07, false, "Top");
        return m;
    }

    static Mesh Picket()
    {
        Mesh m = new Mesh();
        m.Body(0, new[]
        {
            new[] { 11.0, -0.25, 0, 0 },
            new[] { 10.5, -0.22, 1.30, 1.05 },
            new[] { 9.4, -0.10, 2.10, 1.95 },
            new[] { 7.8, 0.00, 2.60, 2.60 },
            new[] { -3.0, 0.00, 2.60, 2.60 },
            new[] { -7.0, 0.60, 1.60, 1.60 },
            new[] { -10.2, 1.10, 0.60, 0.60 },
            new[] { -11.0, 1.25, 0, 0 },
        }, 10, "Top", null, null);
        m.Body(0, new[]
        {
            new[] { 9.9, 0.85, 0, 0 },
            new[] { 9.1, 1.02, 1.90, 0.70 },
            new[] { 8.1, 1.12, 2.10, 0.60 },
            new[] { 7.4, 1.05, 0, 0 },
        }, 8, "Glass", null, null);
        m.Surface(0.8, 1.30, 2.6, 3.6, 1.8, 13.7, 1, 0.03, 0.6, 0.12, true, "Top");
        foreach (double x in new[] { 5.0, -5.0 })
        {
            m.Body(x, new[]
            {
                new[] { 6.1, 0.95, 0, 0 },
                new[] { 5.5, 0.95, 0.60, 0.60 },
                new[] { 4.7, 0.95, 1.20, 1.30 },
                new[] { 0.0, 1.00, 1.30, 1.50 },
                new[] { -1.6, 1.10, 0.60, 0.70 },
            }, 10, "Engine", null, "Engine");
        }
        m.Disc(3.70, -2.0, 3.7, 0.75, 16, "Dome", "Band", "Dome");
        m.Box(0, 2.45, -0.9, 0.30, 2.5, 0.50, "Top");
        m.Box(0, 2.45, -3.1, 0.30, 2.5, 0.50, "Top");
        m.Surface(0.3, 1.15, -7.2, 2.6, 1.4, 5.0, 1, 0.06, 1.0, 0.08, true, "Top");
        m.Surface(0, 1.20, -6.4, 3.6, 1.8, 3.6, 0, 1, 2.2, 0.08, false, "Top");
        return m;
    }

    static Mesh Transport()
    {
        Mesh m = new Mesh();
        m.Body(0, new[]
        {
            new[] { 15.0, -0.30, 0, 0 },
            new[] { 14.4, -0.25, 1.70, 1.55 },
            new[] { 13.0, 0.00, 3.00, 2.90 },
            new[] { 11.0, 0.10, 3.80, 3.80 },
            new[] { -4.0, 0.10, 3.90, 3.90 },
            new[] { -8.0, 0.80, 3.20, 2.90 },
            new[] { -12.0, 1.70, 1.80, 1.60 },
            new[] { -15.0, 2.30, 0, 0 },
        }, 12, "Top", null, null);
        m.Body(0, new[]
        {
            new[] { 13.7, 1.30, 0, 0 },
            new[] { 12.8, 1.72, 2.60, 0.80 },
            new[] { 11.7, 1.90, 2.80, 0.60 },
            new[] { 11.0, 1.85, 0, 0 },
        }, 8, "Glass", null, null);
        m.Surface(1.2, 1.95, 3.6, 5.2, 2.4, 18.8, 1, -0.012, 1.0, 0.14, true, "Top");
        foreach (double x in new[] { 5.6, -5.6, 10.6, -10.6 })
        {
            double y = 1.55 - 0.012 * Math.Abs(x);
            m.Body(x, new[]
            {
                new[] { 7.2, y, 0, 0 },
                new[] { 6.6, y, 0.70, 0.70 },
                new[] { 5.6, y, 1.30, 1.40 },
                new[] { 1.2, y + 0.05, 1.40, 1.60 },
                new[] { -0.8, y + 0.15, 0.70, 0.80 },
            }, 10, "Engine", null, "Engine");
        }
        m.Surface(0.5, 2.00, -10.8, 4.4, 2.0, 7.5, 1, 0.02, 2.0, 0.09, true, "Top");
        m.Surface(0, 2.60, -9.5, 6.0, 2.8, 6.0, 0, 1, 3.5, 0.09, false, "Top");
        return m;
    }

    static Mesh Tanker()
    {
        Mesh m = new Mesh();
        m.Body(0, new[]
        {
            new[] { 21.0, -0.60, 0, 0 },
            new[] { 20.2, -0.50, 1.60, 1.60 },
            new[] { 18.6, -0.20, 3.00, 3.20 },
            new[] { 16.0, 0.00, 3.80, 4.00 },
            new[] { -10.0, 0.00, 3.80, 4.00 },
            new[] { -15.0, 0.60, 2.80, 3.00 },
            new[] { -19.0, 1.40, 1.40, 1.60 },
            new[] { -21.0, 1.90, 0, 0 },
        }, 12, "Top", null, null);
        m.Body(0, new[]
        {
            new[] { 19.3, 1.10, 0, 0 },
            new[] { 18.4, 1.45, 2.60, 0.80 },
            new[] { 17.4, 1.65, 2.80, 0.60 },
            new[] { 16.8, 1.60, 0, 0 },
        }, 8, "Glass", null, null);
        m.Surface(1.5, -1.20, 5.0, 8.0, 2.2, 18.5, 1, 0.075, 9.0, 0.10, true, "Top");
        foreach (double x in new[] { 7.5, -7.5 })
        {
            m.Body(x, new[]
            {
                new[] { 5.6, -1.85, 1.90, 1.90 },
                new[] { 4.7, -1.85, 2.30, 2.30 },
                new[] { 1.2, -1.85, 2.10, 2.10 },
                new[] { -0.8, -1.85, 1.20, 1.20 },
            }, 12, "Engine", "Intake", "Nozzle");
        }
        m.Surface(0.5, 0.90, -15.5, 4.6, 1.8, 7.5, 1, 0.08, 4.0, 0.09, true, "Top");
        m.Surface(0, 1.80, -14.0, 6.4, 2.4, 6.5, 0, 1, 5.0, 0.09, false, "Top");
        m.Body(0, new[]
        {
            new[] { -15.5, -0.70, 0.50, 0.50 },
            new[] { -19.5, -1.70, 0.40, 0.40 },
            new[] { -23.5, -2.80, 0.30, 0.30 },
            new[] { -23.9, -2.90, 0, 0 },
        }, 6, "Engine", "Engine", null);
        return m;
    }
}
