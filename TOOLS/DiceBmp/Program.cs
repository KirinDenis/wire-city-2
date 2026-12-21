// ============================================================================
//  DiceBmp - the texture of lesson 2C: a die, unfolded into a cross, as an
//  uncompressed 8-bit BMP that CUBE3.ASM reads with DOS.
//
//      dotnet run --project TOOLS\DiceBmp -- LESSONS\L44\DICE.BMP
//
//  128 x 128 pixels, 32 to a face, laid out as DICE.OBJ's vt lines expect
//  (u to the right, v UP, both 0..1):
//
//      v 0.75..1     unused - a dark checker
//      v 0.50..0.75  .      top 2   .       .
//      v 0.25..0.50  left 4 front 1 right 3 back 6
//      v 0.00..0.25  .      bottom 5 .      .
//
//  A BMP keeps its rows BOTTOM FIRST, so the file's first row is v = 0 -
//  the same way up as the vt lines, and CUBE3 indexes the rows by v as they
//  come. Sixteen colours, so the DOS program can lay them into DAC 0..15.
// ============================================================================
using System.Text;

const int Size = 128;
const int Cell = 32;

string outPath = args.Length > 0 ? args[0] : "DICE.BMP";

// The palette: blue, green, red - BMP's order - in 0..255.
byte[][] palette =
{
    new byte[] { 52, 44, 40 },     // 0  the unused area, dark
    new byte[] { 66, 56, 52 },     // 1  the unused area, light
    new byte[] { 36, 30, 30 },     // 2  a face's border
    new byte[] { 60, 30, 24 },     // 3  a pip: dark navy
    new byte[] { 224, 236, 240 },  // 4  face 1, front: cream
    new byte[] { 150, 235, 250 },  // 5  face 2, top: yellow
    new byte[] { 240, 200, 170 },  // 6  face 3, right: blue
    new byte[] { 170, 225, 170 },  // 7  face 4, left: green
    new byte[] { 190, 180, 240 },  // 8  face 5, bottom: pink
    new byte[] { 150, 200, 250 },  // 9  face 6, back: orange
    new byte[] { 0, 0, 0 },
    new byte[] { 0, 0, 0 },
    new byte[] { 0, 0, 0 },
    new byte[] { 0, 0, 0 },
    new byte[] { 0, 0, 0 },
    new byte[] { 0, 0, 0 },
};

byte[] pixels = new byte[Size * Size];      // [py * Size + px], py = 0 at the BOTTOM

// The checker everywhere first.
for (int py = 0; py < Size; py++)
{
    for (int px = 0; px < Size; px++)
    {
        pixels[py * Size + px] = (byte)(((px / 8) + (py / 8)) % 2);
    }
}

// The six faces: (column, row from the bottom, pips).
int[][] faces =
{
    new[] { 0, 1, 4 },     // left
    new[] { 1, 1, 1 },     // front
    new[] { 2, 1, 3 },     // right
    new[] { 3, 1, 6 },     // back
    new[] { 1, 2, 2 },     // top
    new[] { 1, 0, 5 },     // bottom
};

foreach (int[] face in faces)
{
    int x0 = face[0] * Cell;
    int y0 = face[1] * Cell;
    int pips = face[2];
    byte fill = (byte)(3 + pips);
    for (int y = 0; y < Cell; y++)
    {
        for (int x = 0; x < Cell; x++)
        {
            bool edge = x == 0 || y == 0 || x == Cell - 1 || y == Cell - 1;
            pixels[(y0 + y) * Size + x0 + x] = edge ? (byte)2 : fill;
        }
    }
    foreach ((int, int) pip in Pips(pips))
    {
        int cx = x0 + pip.Item1;
        int cy = y0 + pip.Item2;
        for (int y = -4; y <= 4; y++)
        {
            for (int x = -4; x <= 4; x++)
            {
                if (x * x + y * y <= 13)
                {
                    pixels[(cy + y) * Size + cx + x] = 3;
                }
            }
        }
    }
}

// The file: BITMAPFILEHEADER, BITMAPINFOHEADER, the palette, the rows.
int paletteBytes = palette.Length * 4;
int dataOffset = 14 + 40 + paletteBytes;
using (FileStream f = File.Create(outPath))
using (BinaryWriter w = new BinaryWriter(f, Encoding.ASCII))
{
    w.Write((byte)'B');
    w.Write((byte)'M');
    w.Write(dataOffset + pixels.Length);    // the file's size
    w.Write(0);                             // reserved
    w.Write(dataOffset);                    // where the rows start
    w.Write(40);                            // this header's size
    w.Write(Size);                          // width
    w.Write(Size);                          // height: above nought, rows bottom first
    w.Write((short)1);                      // planes
    w.Write((short)8);                      // bits a pixel
    w.Write(0);                             // no compression
    w.Write(pixels.Length);
    w.Write(2835);                          // 72 dots an inch, both ways
    w.Write(2835);
    w.Write(palette.Length);                // colours used
    w.Write(palette.Length);                // colours important
    foreach (byte[] c in palette)
    {
        w.Write(c[0]);
        w.Write(c[1]);
        w.Write(c[2]);
        w.Write((byte)0);
    }
    w.Write(pixels);                        // 128 is a multiple of 4: no padding
}
Console.WriteLine($"{outPath}: {Size} x {Size}, 8 bits, {palette.Length} colours, {dataOffset + pixels.Length} bytes");

// A die's pips in a 32-pixel face, x right and y up: 8, 16 and 24 across.
static List<(int, int)> Pips(int n)
{
    const int a = 8;
    const int c = 16;
    const int b = 24;
    List<(int, int)> p = new List<(int, int)>();
    if (n % 2 == 1)
    {
        p.Add((c, c));
    }
    if (n >= 2)
    {
        p.Add((a, b));
        p.Add((b, a));
    }
    if (n >= 4)
    {
        p.Add((a, a));
        p.Add((b, b));
    }
    if (n == 6)
    {
        p.Add((a, c));
        p.Add((b, c));
    }
    return p;
}
