// ============================================================================
//  RealMap - a real place as a map the flight can read: 64 x 64 bytes of
//  height, from the open Terrain Tiles (SRTM and other public sources).
//
//      dotnet run --project TOOLS\RealMap -c Release -- TILES LAT LON OUT.MAP [/png PREVIEW.PNG]
//
//      TILES   a folder of Terrarium tiles at zoom 11, TILES\x\y.png, as
//              AWS Open Data serves them:
//              https://s3.amazonaws.com/elevation-tiles-prod/terrarium/11/x/y.png
//      LAT LON the middle of the map, degrees (north and east positive)
//      OUT.MAP 4096 bytes, the game's HMAP order: byte [i*64 + j] is node i
//              east, node j north - HGET's BX*64 + DX
//
//  THE GRID. A node is 1024 world units, and a unit is 0.4 m: 409.6 m. The
//  map is 64 nodes a side, 26.2 km. Node (32, 32) is LAT LON.
//
//  THE HEIGHT. A Terrarium pixel is (R*256 + G + B/256) - 32768 metres.
//  A node is the AVERAGE of every pixel inside its 409.6 m square (about
//  5 x 5 of them at zoom 11) - downsampling, not picking one: one pixel
//  would land on a roof or a ditch.
//
//  THE BYTE. 0 is the sea: the average at or below 0.5 m. Land is
//  1 + metres / 6.4, rounded, at most 255 - so 1632 m is the top, and one
//  step is 16 world units. The game's WORLDH is that: byte * 16.
//
//  The tiles' terms: https://github.com/tilezen/joerd/blob/master/docs/attribution.md
//  - the map file and the lesson carry the line it asks for.
// ============================================================================

using System.IO.Compression;

static class Program
{
    const int Zoom = 11;
    const int TileSize = 256;
    const int Nodes = 64;
    const double NodeMetres = 409.6;
    const double StepMetres = 6.4;
    const double EarthCircumference = 40075016.686;

    static readonly Dictionary<(int, int), double[]> Tiles = new Dictionary<(int, int), double[]>();
    static string TileDir;

    static int Main(string[] args)
    {
        if (args.Length < 4)
        {
            Console.Error.WriteLine("RealMap TILES LAT LON OUT.MAP [/png PREVIEW.PNG]");
            return 1;
        }
        TileDir = args[0];
        double lat0 = double.Parse(args[1], System.Globalization.CultureInfo.InvariantCulture);
        double lon0 = double.Parse(args[2], System.Globalization.CultureInfo.InvariantCulture);
        string outPath = args[3];
        string pngPath = null;
        for (int a = 4; a < args.Length - 1; a++)
        {
            if (args[a].Equals("/png", StringComparison.OrdinalIgnoreCase))
            {
                pngPath = args[a + 1];
            }
        }

        // Metres per degree at this latitude: a degree of latitude is 110.57 km,
        // a degree of longitude 111.32 km times cos(latitude).
        double mPerDegLat = 110574.0;
        double mPerDegLon = 111320.0 * Math.Cos(lat0 * Math.PI / 180.0);
        // A pixel at zoom 11, in metres on the ground here.
        double pixelMetres = EarthCircumference * Math.Cos(lat0 * Math.PI / 180.0) / (TileSize << Zoom);

        byte[] map = new byte[Nodes * Nodes];
        double[] metres = new double[Nodes * Nodes];
        double top = double.MinValue;
        int sea = 0;
        for (int i = 0; i < Nodes; i++)
        {
            for (int j = 0; j < Nodes; j++)
            {
                // The node's square: its south-west corner to its north-east one.
                double x0 = (i - Nodes / 2) * NodeMetres;
                double z0 = (j - Nodes / 2) * NodeMetres;
                double sum = 0.0;
                int count = 0;
                for (double dz = pixelMetres / 2; dz < NodeMetres; dz += pixelMetres)
                {
                    for (double dx = pixelMetres / 2; dx < NodeMetres; dx += pixelMetres)
                    {
                        double lat = lat0 + (z0 + dz) / mPerDegLat;
                        double lon = lon0 + (x0 + dx) / mPerDegLon;
                        sum += HeightAt(lat, lon);
                        count++;
                    }
                }
                double h = sum / count;
                metres[i * Nodes + j] = h;
                top = Math.Max(top, h);
                byte b;
                if (h <= 0.5)
                {
                    b = 0;
                    sea++;
                }
                else
                {
                    b = (byte)Math.Clamp(1 + (int)Math.Round(h / StepMetres), 1, 255);
                }
                map[i * Nodes + j] = b;
            }
        }
        File.WriteAllBytes(outPath, map);
        Console.WriteLine($"{outPath}: {Nodes}x{Nodes}, the middle {lat0:F4} N {lon0:F4} E, "
            + $"a node {NodeMetres} m ({pixelMetres:F1} m a pixel), the top {top:F0} m, "
            + $"{sea} nodes of sea of {Nodes * Nodes}");
        if (pngPath != null)
        {
            WritePreview(pngPath, map);
            Console.WriteLine($"{pngPath}: north up, one pixel a node, times 4");
        }
        return 0;
    }

    // ---- one point's height, from the tile it falls in ----------------------
    static double HeightAt(double lat, double lon)
    {
        double n = TileSize << Zoom;
        double px = (lon + 180.0) / 360.0 * n;
        double latRad = lat * Math.PI / 180.0;
        double py = (1.0 - Math.Log(Math.Tan(latRad) + 1.0 / Math.Cos(latRad)) / Math.PI) / 2.0 * n;
        int tx = (int)(px / TileSize);
        int ty = (int)(py / TileSize);
        double[] tile = Tile(tx, ty);
        int x = (int)px - tx * TileSize;
        int y = (int)py - ty * TileSize;
        return tile[y * TileSize + x];
    }

    static double[] Tile(int tx, int ty)
    {
        if (Tiles.TryGetValue((tx, ty), out double[] cached))
        {
            return cached;
        }
        string path = Path.Combine(TileDir, tx.ToString(), ty + ".png");
        if (!File.Exists(path))
        {
            throw new FileNotFoundException($"no tile {tx}/{ty} - the map reaches past the tiles downloaded", path);
        }
        byte[] rgb = Png.ReadRgb(path, out int w, out int h);
        if (w != TileSize || h != TileSize)
        {
            throw new InvalidDataException($"{path}: {w}x{h}, not {TileSize}x{TileSize}");
        }
        double[] heights = new double[TileSize * TileSize];
        for (int p = 0; p < heights.Length; p++)
        {
            heights[p] = rgb[p * 3] * 256.0 + rgb[p * 3 + 1] + rgb[p * 3 + 2] / 256.0 - 32768.0;
        }
        Tiles[(tx, ty)] = heights;
        return heights;
    }

    // ---- the map as a picture, to look at before flying it ------------------
    static void WritePreview(string path, byte[] map)
    {
        const int Scale = 4;
        int size = Nodes * Scale;
        byte[] rgb = new byte[size * size * 3];
        for (int y = 0; y < size; y++)
        {
            for (int x = 0; x < size; x++)
            {
                int i = x / Scale;
                int j = Nodes - 1 - y / Scale;          // north up
                byte b = map[i * Nodes + j];
                int o = (y * size + x) * 3;
                if (b == 0)
                {
                    rgb[o] = 30; rgb[o + 1] = 70; rgb[o + 2] = 150;
                }
                else
                {
                    int g = Math.Min(255, 60 + b);
                    rgb[o] = (byte)(b * 3 / 4); rgb[o + 1] = (byte)g; rgb[o + 2] = (byte)(b / 2);
                }
            }
        }
        Png.WriteRgb(path, rgb, size, size);
    }
}

// ============================================================================
//  PNG, just enough: 8-bit RGB or RGBA, not interlaced. The pixels are one
//  zlib stream across the IDAT chunks, a filter byte in front of every row.
// ============================================================================
static class Png
{
    public static byte[] ReadRgb(string path, out int width, out int height)
    {
        byte[] file = File.ReadAllBytes(path);
        int pos = 8;                                    // past the signature
        width = 0;
        height = 0;
        int channels = 3;
        using MemoryStream idat = new MemoryStream();
        while (pos < file.Length)
        {
            int len = (file[pos] << 24) | (file[pos + 1] << 16) | (file[pos + 2] << 8) | file[pos + 3];
            string type = System.Text.Encoding.ASCII.GetString(file, pos + 4, 4);
            int data = pos + 8;
            if (type == "IHDR")
            {
                width = (file[data] << 24) | (file[data + 1] << 16) | (file[data + 2] << 8) | file[data + 3];
                height = (file[data + 4] << 24) | (file[data + 5] << 16) | (file[data + 6] << 8) | file[data + 7];
                int depth = file[data + 8];
                int colour = file[data + 9];
                int interlace = file[data + 12];
                if (depth != 8 || (colour != 2 && colour != 6) || interlace != 0)
                {
                    throw new InvalidDataException($"{path}: depth {depth}, colour {colour}, interlace {interlace} - only 8-bit RGB(A)");
                }
                channels = colour == 6 ? 4 : 3;
            }
            else if (type == "IDAT")
            {
                idat.Write(file, data, len);
            }
            else if (type == "IEND")
            {
                break;
            }
            pos = data + len + 4;                       // past the CRC
        }
        idat.Position = 0;
        using ZLibStream z = new ZLibStream(idat, CompressionMode.Decompress);
        int stride = width * channels;
        byte[] raw = new byte[(stride + 1) * height];
        int got = 0;
        while (got < raw.Length)
        {
            int n = z.Read(raw, got, raw.Length - got);
            if (n == 0)
            {
                throw new InvalidDataException($"{path}: the pixels end early");
            }
            got += n;
        }
        byte[] pixels = new byte[stride * height];
        for (int y = 0; y < height; y++)
        {
            int filter = raw[y * (stride + 1)];
            int src = y * (stride + 1) + 1;
            int dst = y * stride;
            for (int x = 0; x < stride; x++)
            {
                int a = x >= channels ? pixels[dst + x - channels] : 0;
                int b = y > 0 ? pixels[dst - stride + x] : 0;
                int c = (x >= channels && y > 0) ? pixels[dst - stride + x - channels] : 0;
                int v = raw[src + x];
                switch (filter)
                {
                    case 0:
                        break;
                    case 1:
                        v += a;
                        break;
                    case 2:
                        v += b;
                        break;
                    case 3:
                        v += (a + b) / 2;
                        break;
                    case 4:
                        v += Paeth(a, b, c);
                        break;
                    default:
                        throw new InvalidDataException($"{path}: filter {filter} on row {y}");
                }
                pixels[dst + x] = (byte)v;
            }
        }
        if (channels == 3)
        {
            return pixels;
        }
        byte[] rgb = new byte[width * height * 3];
        for (int p = 0; p < width * height; p++)
        {
            rgb[p * 3] = pixels[p * 4];
            rgb[p * 3 + 1] = pixels[p * 4 + 1];
            rgb[p * 3 + 2] = pixels[p * 4 + 2];
        }
        return rgb;
    }

    static int Paeth(int a, int b, int c)
    {
        int p = a + b - c;
        int pa = Math.Abs(p - a);
        int pb = Math.Abs(p - b);
        int pc = Math.Abs(p - c);
        if (pa <= pb && pa <= pc)
        {
            return a;
        }
        if (pb <= pc)
        {
            return b;
        }
        return c;
    }

    public static void WriteRgb(string path, byte[] rgb, int width, int height)
    {
        using MemoryStream raw = new MemoryStream();
        for (int y = 0; y < height; y++)
        {
            raw.WriteByte(0);                           // filter: none
            raw.Write(rgb, y * width * 3, width * 3);
        }
        using MemoryStream packed = new MemoryStream();
        using (ZLibStream z = new ZLibStream(packed, CompressionLevel.Optimal, true))
        {
            raw.Position = 0;
            raw.CopyTo(z);
        }
        using FileStream f = File.Create(path);
        f.Write(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 });
        byte[] ihdr = new byte[13];
        WriteInt(ihdr, 0, width);
        WriteInt(ihdr, 4, height);
        ihdr[8] = 8;
        ihdr[9] = 2;
        Chunk(f, "IHDR", ihdr);
        Chunk(f, "IDAT", packed.ToArray());
        Chunk(f, "IEND", Array.Empty<byte>());
    }

    static void WriteInt(byte[] b, int at, int v)
    {
        b[at] = (byte)(v >> 24);
        b[at + 1] = (byte)(v >> 16);
        b[at + 2] = (byte)(v >> 8);
        b[at + 3] = (byte)v;
    }

    static void Chunk(Stream f, string type, byte[] data)
    {
        byte[] head = new byte[8];
        WriteInt(head, 0, data.Length);
        System.Text.Encoding.ASCII.GetBytes(type, 0, 4, head, 4);
        f.Write(head);
        f.Write(data);
        uint crc = Crc(head, 4, 4, 0xFFFFFFFF);
        crc = Crc(data, 0, data.Length, crc) ^ 0xFFFFFFFF;
        byte[] tail = new byte[4];
        WriteInt(tail, 0, (int)crc);
        f.Write(tail);
    }

    static uint Crc(byte[] b, int at, int n, uint crc)
    {
        for (int k = at; k < at + n; k++)
        {
            crc ^= b[k];
            for (int bit = 0; bit < 8; bit++)
            {
                crc = (crc & 1) != 0 ? 0xEDB88320 ^ (crc >> 1) : crc >> 1;
            }
        }
        return crc;
    }
}
