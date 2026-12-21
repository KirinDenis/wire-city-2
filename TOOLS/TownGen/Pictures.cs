// ============================================================================
//  The pictures: 64 x 64, one palette of 16 colours for all of them
//
//  A facade's picture is 12 m by 12 m - four bays across, four floors up -
//  so a cell of 16 x 16 is one window's bay of one floor. At the distance
//  the town is seen from, that is about a pixel of picture to a pixel of
//  screen: a frame one pixel wide stays one pixel wide and does not
//  shimmer. The sixteen windows of a picture are not all alike - some show
//  the sky, some are dark, some have their blinds down - the way a real
//  wall of windows looks.
//
//  A window is 8 wide and 13 high: two Fibonacci numbers, so its sides are
//  in the golden ratio, as the old builders drew them.
// ============================================================================
using System.Text;

static class Pictures
{
    const int Size = 64;

    // red, green, blue
    static readonly int[][] Palette =
    {
        new[] { 34, 46, 64 },      // 0  glass: dark
        new[] { 132, 172, 206 },   // 1  glass: the sky in it
        new[] { 240, 238, 230 },   // 2  white: frames, bands, sills
        new[] { 236, 218, 178 },   // 3  cream
        new[] { 190, 94, 62 },     // 4  brick: terracotta
        new[] { 132, 62, 44 },     // 5  brick: the dark course
        new[] { 230, 186, 86 },    // 6  yellow
        new[] { 64, 140, 152 },    // 7  teal: glass, shutters
        new[] { 200, 200, 194 },   // 8  light grey: a slab, a mullion
        new[] { 108, 110, 114 },   // 9  grey: a frame, a plinth
        new[] { 206, 54, 46 },     // 10 red: the awnings
        new[] { 160, 202, 172 },   // 11 mint
        new[] { 232, 154, 116 },   // 12 peach
        new[] { 184, 74, 44 },     // 13 a tile
        new[] { 112, 40, 26 },     // 14 a tile's shadow
        new[] { 46, 36, 32 },      // 15 dark brown: a shop's inside, a door
    };

    public static void WriteAll(string dir, Random rnd)
    {
        Write(Path.Combine(dir, "BRICK.BMP"), Brick(rnd));
        Write(Path.Combine(dir, "CREAM.BMP"), Cream(rnd));
        Write(Path.Combine(dir, "YELLOW.BMP"), Yellow(rnd));
        Write(Path.Combine(dir, "GLASS.BMP"), Glass(rnd));
        Write(Path.Combine(dir, "MINT.BMP"), Mint(rnd));
        Write(Path.Combine(dir, "PEACH.BMP"), Peach(rnd));
        Write(Path.Combine(dir, "SHOP.BMP"), Shop(rnd));
        Write(Path.Combine(dir, "TILES.BMP"), Tiles());
    }

    // For the game's cities (CityGen): the sixteen colours, and the eight
    // pictures in the order CityGen names them.
    public static int[][] Colours => Palette;

    public static List<byte[]> ForCities(Random rnd)
    {
        return new List<byte[]> { Brick(rnd), Cream(rnd), Yellow(rnd), Glass(rnd), Mint(rnd), Peach(rnd), Row(rnd), Tiles() };
    }

    // A row of tube houses, the street front of a Vietnamese town: four
    // houses 3 m wide to the picture, each its own colour, an open shop
    // front on the ground floor, a window and a white balcony on each floor
    // over it. 4 floors to the picture: rows are built 4 floors at most.
    static byte[] Row(Random rnd)
    {
        byte[] walls = { 12, 11, 6, 3, 7, 2 };
        byte[] p = Fill(3);
        for (int h = 0; h < 4; h++)
        {
            int x = h * 16;
            byte c = walls[rnd.Next(walls.Length)];
            Rect(p, x, 0, x + 16, Size, c);
            Rect(p, x, 0, x + 1, Size, 9);              // the party wall between houses
            Rect(p, x + 2, 0, x + 15, 12, 15);          // the shop: open to the street
            Rect(p, x + 2, 10, x + 15, 12, 9);          // its rolled-up shutter
            for (int f = 1; f < 4; f++)
            {
                int y = f * 16;
                Window(p, x + 4, y + 4, x + 13, y + 14, 2, rnd);
                Rect(p, x + 2, y + 1, x + 15, y + 4, 2);  // the balcony's rail
                Rect(p, x + 2, y, x + 15, y + 1, 9);      // its slab's shadow
            }
        }
        return p;
    }
    // [y * 64 + x], y = 0 at the BOTTOM: v = 0
    static byte[] Fill(byte c)
    {
        byte[] p = new byte[Size * Size];
        Array.Fill(p, c);
        return p;
    }

    static void Rect(byte[] p, int x0, int y0, int x1, int y1, byte c)
    {
        for (int y = y0; y < y1; y++)
        {
            for (int x = x0; x < x1; x++)
            {
                p[y * Size + x] = c;
            }
        }
    }

    // A window: its frame, and the glass inside one pixel in - dark, or
    // the sky in its upper part, or the sky all over, or a blind half down.
    static void Window(byte[] p, int x0, int y0, int x1, int y1, byte frame, Random rnd)
    {
        Rect(p, x0, y0, x1, y1, frame);
        int gx0 = x0 + 1;
        int gy0 = y0 + 1;
        int gx1 = x1 - 1;
        int gy1 = y1 - 1;
        int k = rnd.Next(10);
        if (k < 5)
        {
            Rect(p, gx0, gy0, gx1, gy1, 0);
            Rect(p, gx0, gy1 - (gy1 - gy0) / 3, gx1, gy1, 1);
        }
        else if (k < 8)
        {
            Rect(p, gx0, gy0, gx1, gy1, 1);
            Rect(p, gx0, gy0, gx1, gy0 + 3, 0);
        }
        else
        {
            Rect(p, gx0, gy0, gx1, gy1, 0);
            Rect(p, gx0, gy1 - (gy1 - gy0) / 2, gx1, gy1, 2);
        }
        // the bar between the two halves of the window
        int mx = (x0 + x1) / 2;
        Rect(p, mx, gy0, mx + 1, gy1, frame);
    }

    // Terracotta, a darker course at each floor, white frames and sills.
    static byte[] Brick(Random rnd)
    {
        byte[] p = Fill(4);
        for (int cy = 0; cy < 4; cy++)
        {
            Rect(p, 0, cy * 16, Size, cy * 16 + 2, 5);
            for (int cx = 0; cx < 4; cx++)
            {
                int x = cx * 16;
                int y = cy * 16;
                Window(p, x + 4, y + 3, x + 12, y + 16, 2, rnd);
                Rect(p, x + 3, y + 2, x + 13, y + 3, 2);
            }
        }
        return p;
    }

    // Cream plaster, grey slabs, dark frames, teal shutters on some.
    static byte[] Cream(Random rnd)
    {
        byte[] p = Fill(3);
        for (int cy = 0; cy < 4; cy++)
        {
            Rect(p, 0, cy * 16, Size, cy * 16 + 2, 8);
            for (int cx = 0; cx < 4; cx++)
            {
                int x = cx * 16;
                int y = cy * 16;
                Window(p, x + 4, y + 2, x + 12, y + 15, 9, rnd);
                if ((cx + cy) % 2 == 0)
                {
                    Rect(p, x + 1, y + 2, x + 4, y + 15, 7);
                    Rect(p, x + 12, y + 2, x + 15, y + 15, 7);
                }
            }
        }
        return p;
    }

    // Yellow, a white band along each floor, white frames.
    static byte[] Yellow(Random rnd)
    {
        byte[] p = Fill(6);
        for (int cy = 0; cy < 4; cy++)
        {
            Rect(p, 0, cy * 16, Size, cy * 16 + 3, 2);
            for (int cx = 0; cx < 4; cx++)
            {
                int x = cx * 16;
                int y = cy * 16;
                Window(p, x + 4, y + 3, x + 12, y + 16, 2, rnd);
            }
        }
        return p;
    }

    // A wall of glass: teal, a grey band at each floor, a light mullion at
    // each half bay, and the sky going across it on a slant.
    static byte[] Glass(Random rnd)
    {
        byte[] p = Fill(7);
        for (int y = 0; y < Size; y++)
        {
            for (int x = 0; x < Size; x++)
            {
                int s = (x + 2 * y) % 64;
                if (s < 14)
                {
                    p[y * Size + x] = 1;
                }
            }
        }
        for (int cy = 0; cy < 4; cy++)
        {
            for (int cx = 0; cx < 8; cx++)
            {
                if (rnd.Next(6) == 0)
                {
                    Rect(p, cx * 8 + 1, cy * 16 + 3, cx * 8 + 8, cy * 16 + 16, 0);
                }
            }
            Rect(p, 0, cy * 16, Size, cy * 16 + 3, 9);
        }
        for (int x = 0; x < Size; x += 8)
        {
            Rect(p, x, 0, x + 1, Size, 8);
        }
        return p;
    }

    // Mint, white piers between the bays and a white cornice at each
    // floor, white frames.
    static byte[] Mint(Random rnd)
    {
        byte[] p = Fill(11);
        for (int cy = 0; cy < 4; cy++)
        {
            Rect(p, 0, cy * 16 + 14, Size, cy * 16 + 16, 2);
            for (int cx = 0; cx < 4; cx++)
            {
                int x = cx * 16;
                int y = cy * 16;
                Rect(p, x, y, x + 2, y + 16, 2);
                Window(p, x + 5, y + 1, x + 13, y + 14, 2, rnd);
            }
        }
        return p;
    }

    // Peach, white frames, a little white balcony under every other window.
    static byte[] Peach(Random rnd)
    {
        byte[] p = Fill(12);
        for (int cy = 0; cy < 4; cy++)
        {
            for (int cx = 0; cx < 4; cx++)
            {
                int x = cx * 16;
                int y = cy * 16;
                Window(p, x + 4, y + 2, x + 12, y + 15, 2, rnd);
                if ((cx + cy) % 2 == 1)
                {
                    Rect(p, x + 2, y + 1, x + 14, y + 6, 2);
                    Rect(p, x + 2, y, x + 14, y + 1, 9);
                }
            }
        }
        return p;
    }

    // The shops: 12 m across but only one floor - 3 m - up, so a row of
    // the picture is 5 cm and a column 19 cm: four shop windows in dark
    // frames, a door, the signs, and at the top the awning's stripes, which
    // the awnings themselves take.
    static byte[] Shop(Random rnd)
    {
        byte[] p = Fill(15);
        Rect(p, 0, 0, Size, 4, 9);
        byte[] signs = { 10, 7, 6, 2 };
        int door = rnd.Next(4);
        for (int b = 0; b < 4; b++)
        {
            int x = b * 16;
            Rect(p, x + 1, 4, x + 15, 41, 0);
            Rect(p, x + 1, 28, x + 15, 41, 1);
            Rect(p, x + 8, 4, x + 9, 41, 15);
            if (b == door)
            {
                Rect(p, x + 5, 4, x + 11, 38, 9);
                Rect(p, x + 6, 6, x + 10, 36, 0);
            }
            Rect(p, x + 2, 43, x + 14, 49, signs[(b + door) % 4]);
        }
        for (int x = 0; x < Size; x++)
        {
            byte c = (x / 4) % 2 == 0 ? (byte)10 : (byte)2;
            Rect(p, x, 51, x + 1, Size, c);
        }
        return p;
    }

    // 4 m by 4 m of roof: four rows of tiles, a metre each, their joints
    // half a tile over from the row below.
    static byte[] Tiles()
    {
        byte[] p = Fill(13);
        for (int row = 0; row < 4; row++)
        {
            Rect(p, 0, row * 16, Size, row * 16 + 4, 14);
            for (int x = (row % 2) * 8; x < Size; x += 16)
            {
                Rect(p, x, row * 16 + 4, x + 1, row * 16 + 16, 14);
            }
        }
        return p;
    }

    // An uncompressed 8-bit BMP: the two headers, 16 colours, the rows
    // bottom first.
    static void Write(string path, byte[] pixels)
    {
        int colours = Palette.Length;
        int offset = 14 + 40 + colours * 4;
        using (FileStream f = File.Create(path))
        using (BinaryWriter b = new BinaryWriter(f))
        {
            b.Write((byte)'B');
            b.Write((byte)'M');
            b.Write(offset + pixels.Length);
            b.Write(0);
            b.Write(offset);
            b.Write(40);
            b.Write(Size);
            b.Write(Size);
            b.Write((short)1);
            b.Write((short)8);
            b.Write(0);
            b.Write(pixels.Length);
            b.Write(2835);
            b.Write(2835);
            b.Write(colours);
            b.Write(colours);
            foreach (int[] c in Palette)
            {
                b.Write((byte)c[2]);
                b.Write((byte)c[1]);
                b.Write((byte)c[0]);
                b.Write((byte)0);
            }
            b.Write(pixels);
        }
        Console.WriteLine(Path.GetFileName(path) + ": " + new FileInfo(path).Length + " bytes");
    }
}
