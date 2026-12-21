// ============================================================================
//  SkinBmp - OWL FLY III's cockpit, as the game itself carries it, into one
//  8-bit BMP a lesson can read at run time and anybody can repaint.
//
//      dotnet run --project TOOLS\SkinBmp -- GAMES\OWLFLY3\SRC\PANELIM.INC
//          GAMES\OWLFLY3\SRC\PALPNL.INC LESSONS\L46\COCKPIT.BMP -base 232 -ncol 24
//
//  THE SOURCE IS THE GAME'S OWN PICTURE, not the artwork: PANELIM.INC is the
//  320 x 200 cockpit OWL FLY III flies with - 64000 palette numbers, 255 the
//  window - and PALPNL.INC its 63 colours at 31..93 (TOOLS\Panel2Inc made
//  both from res\cockpit2_edit.png). The lesson's palette has no 63 free
//  registers; it has the ones -base and -ncol name. So the 63 are cut down
//  to -ncol by a median cut that counts how many pixels each colour paints -
//  a colour on half the panel weighs half the vote - and every pixel takes
//  the nearest of the survivors.
//
//  THE BMP: 320 x 200, 8 bits a pixel, the full 256-entry colour table.
//  Index NOUGHT IS THE WINDOW - see-through, as the lesson's glass layer has
//  always read nought. The skin's colours are at base .. base+ncol-1; every
//  other entry is black and unused. Bottom row first, as BMPs are.
// ============================================================================
using System.Text;

namespace SkinBmp
{
    public static class Program
    {
        const int W = 320;
        const int H = 200;
        const int SRCBASE = 31;          // PALPNL.INC's first register
        const int SRCCLEAR = 255;        // PANELIM.INC's window

        public static int Main(string[] args)
        {
            string imgPath = null;
            string palPath = null;
            string outPath = null;
            int bas = 232;
            int ncol = 24;
            for (int i = 0; i < args.Length; i++)
            {
                if (args[i] == "-base")
                {
                    bas = int.Parse(args[++i]);
                }
                else if (args[i] == "-ncol")
                {
                    ncol = int.Parse(args[++i]);
                }
                else if (imgPath == null)
                {
                    imgPath = args[i];
                }
                else if (palPath == null)
                {
                    palPath = args[i];
                }
                else
                {
                    outPath = args[i];
                }
            }
            if (imgPath == null || palPath == null || outPath == null)
            {
                Console.Error.WriteLine("usage: SkinBmp PANELIM.INC PALPNL.INC OUT.BMP [-base 232] [-ncol 24]");
                return 1;
            }
            if (bas < 1 || ncol < 1 || bas + ncol > 256)
            {
                Console.Error.WriteLine("error: -base and -ncol must stay inside 1..255 (nought is the window)");
                return 1;
            }

            List<int> img = ReadBytes(imgPath);
            List<int> palRaw = ReadBytes(palPath);
            if (img.Count != W * H)
            {
                Console.Error.WriteLine($"error: {imgPath} has {img.Count} numbers, not {W * H}");
                return 1;
            }
            int nsrc = palRaw.Count / 3;
            Console.WriteLine($"{Path.GetFileName(imgPath)}: {img.Count} pixels; {Path.GetFileName(palPath)}: {nsrc} colours");

            // ---- how many pixels each source colour paints ----
            long[] count = new long[nsrc];
            int clear = 0;
            foreach (int v in img)
            {
                if (v == SRCCLEAR)
                {
                    clear++;
                    continue;
                }
                int k = v - SRCBASE;
                if (k < 0 || k >= nsrc)
                {
                    Console.Error.WriteLine($"error: pixel value {v} is outside the panel's {SRCBASE}..{SRCBASE + nsrc - 1}");
                    return 1;
                }
                count[k]++;
            }
            Console.WriteLine($"window: {clear} pixels ({clear * 100 / (W * H)}%), panel: {W * H - clear}");

            // ---- the median cut, weighted by pixels ----
            List<List<int>> boxes = new List<List<int>>();
            List<int> first = new List<int>();
            for (int k = 0; k < nsrc; k++)
            {
                if (count[k] > 0)
                {
                    first.Add(k);
                }
            }
            boxes.Add(first);
            while (boxes.Count < ncol)
            {
                int pick = -1;
                long best = 0;
                int bestCh = 0;
                for (int b = 0; b < boxes.Count; b++)
                {
                    if (boxes[b].Count < 2)
                    {
                        continue;
                    }
                    for (int ch = 0; ch < 3; ch++)
                    {
                        int lo = 255;
                        int hi = 0;
                        long weight = 0;
                        foreach (int k in boxes[b])
                        {
                            int c = palRaw[k * 3 + ch];
                            lo = Math.Min(lo, c);
                            hi = Math.Max(hi, c);
                            weight += count[k];
                        }
                        // a wide box that paints a lot is split first
                        long score = (long)(hi - lo) * (long)Math.Sqrt(weight);
                        if (score > best)
                        {
                            best = score;
                            pick = b;
                            bestCh = ch;
                        }
                    }
                }
                if (pick < 0)
                {
                    break;      // every box is one colour: fewer survive than asked
                }
                List<int> box = boxes[pick];
                int sortCh = bestCh;
                box.Sort((a, b) => palRaw[a * 3 + sortCh].CompareTo(palRaw[b * 3 + sortCh]));
                long total = 0;
                foreach (int k in box)
                {
                    total += count[k];
                }
                long run = 0;
                int cut = 1;
                for (int i = 0; i < box.Count - 1; i++)
                {
                    run += count[box[i]];
                    cut = i + 1;
                    if (run * 2 >= total)
                    {
                        break;
                    }
                }
                List<int> lower = box.GetRange(0, cut);
                List<int> upper = box.GetRange(cut, box.Count - cut);
                boxes[pick] = lower;
                boxes.Add(upper);
            }

            // each box becomes its colours' pixel-weighted mean, in 6 bits
            int n = boxes.Count;
            int[] newPal = new int[n * 3];
            for (int b = 0; b < n; b++)
            {
                long sr = 0;
                long sg = 0;
                long sb = 0;
                long sw = 0;
                foreach (int k in boxes[b])
                {
                    sr += palRaw[k * 3] * count[k];
                    sg += palRaw[k * 3 + 1] * count[k];
                    sb += palRaw[k * 3 + 2] * count[k];
                    sw += count[k];
                }
                newPal[b * 3] = (int)((sr + sw / 2) / sw);
                newPal[b * 3 + 1] = (int)((sg + sw / 2) / sw);
                newPal[b * 3 + 2] = (int)((sb + sw / 2) / sw);
            }

            // every source colour to its nearest survivor
            int[] map = new int[nsrc];
            double errSum = 0;
            long errN = 0;
            for (int k = 0; k < nsrc; k++)
            {
                int bestB = 0;
                int bestD = int.MaxValue;
                for (int b = 0; b < n; b++)
                {
                    int dr = palRaw[k * 3] - newPal[b * 3];
                    int dg = palRaw[k * 3 + 1] - newPal[b * 3 + 1];
                    int db = palRaw[k * 3 + 2] - newPal[b * 3 + 2];
                    int d = dr * dr + dg * dg + db * db;
                    if (d < bestD)
                    {
                        bestD = d;
                        bestB = b;
                    }
                }
                map[k] = bestB;
                errSum += Math.Sqrt(bestD) * count[k];
                errN += count[k];
            }
            Console.WriteLine($"colours: {nsrc} -> {n} at {bas}..{bas + n - 1}; mean error {errSum / errN:F2} of 63 per channel-distance");

            // ---- the BMP ----
            byte[] pix = new byte[W * H];
            for (int i = 0; i < W * H; i++)
            {
                int v = img[i];
                if (v == SRCCLEAR)
                {
                    pix[i] = 0;
                }
                else
                {
                    pix[i] = (byte)(bas + map[v - SRCBASE]);
                }
            }
            WriteBmp(outPath, pix, newPal, bas, n);
            Console.WriteLine($"wrote {outPath}: {new FileInfo(outPath).Length} bytes");
            return 0;
        }

        // every number after a "db" on every line, the ;comments left out
        static List<int> ReadBytes(string path)
        {
            List<int> list = new List<int>();
            foreach (string line in File.ReadAllLines(path))
            {
                string s = line;
                int semi = s.IndexOf(';');
                if (semi >= 0)
                {
                    s = s.Substring(0, semi);
                }
                s = s.Trim();
                if (!s.StartsWith("db", StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }
                foreach (string part in s.Substring(2).Split(','))
                {
                    string t = part.Trim();
                    if (t.Length > 0)
                    {
                        list.Add(int.Parse(t));
                    }
                }
            }
            return list;
        }

        // 8-bit BMP: 14-byte file header, 40-byte info header, 256 x BGRA, rows bottom up
        static void WriteBmp(string path, byte[] pix, int[] pal6, int bas, int n)
        {
            int rowLen = W;                       // 320 is already a multiple of 4
            int offBits = 14 + 40 + 256 * 4;
            int size = offBits + rowLen * H;
            using (FileStream fs = new FileStream(path, FileMode.Create))
            using (BinaryWriter w = new BinaryWriter(fs, Encoding.ASCII))
            {
                w.Write((byte)'B');
                w.Write((byte)'M');
                w.Write(size);
                w.Write(0);
                w.Write(offBits);
                w.Write(40);
                w.Write(W);
                w.Write(H);                       // positive: bottom row first
                w.Write((short)1);
                w.Write((short)8);
                w.Write(0);                       // no compression
                w.Write(rowLen * H);
                w.Write(2835);
                w.Write(2835);
                w.Write(256);
                w.Write(0);
                for (int i = 0; i < 256; i++)
                {
                    int r = 0;
                    int g = 0;
                    int b = 0;
                    if (i >= bas && i < bas + n)
                    {
                        int k = i - bas;
                        r = pal6[k * 3] * 255 / 63;    // 6-bit DAC -> 8-bit, the
                        g = pal6[k * 3 + 1] * 255 / 63;//  lesson shifts it back
                        b = pal6[k * 3 + 2] * 255 / 63;
                    }
                    w.Write((byte)b);
                    w.Write((byte)g);
                    w.Write((byte)r);
                    w.Write((byte)0);
                }
                for (int y = H - 1; y >= 0; y--)
                {
                    w.Write(pix, y * W, W);
                }
            }
        }
    }
}
