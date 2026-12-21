{ ==========================================================================
   OBJ - pages 5 to 8.
   ========================================================================== }

{ ==========================================================================
   PAGE 5 - letters, not numbers. "-1.000000" as bytes, and the digits
   turned into a number.
   ========================================================================== }
procedure PageLetters(upto: Integer);
const
  B : array[1..9] of string[3] = ('2Dh', '31h', '2Eh', '30h', '30h', '30h', '30h', '30h', '30h');
  C : array[1..9] of string[3] = ('-', '1', '.', '0', '0', '0', '0', '0', '0');
var i : Integer;
begin
  Big(1, 1, INK, 'LETTERS, NOT NUMBERS');
  Lab(1, 3, INK, 'On the disk, -1.000000 is not a number. It is nine BYTES, the');
  Lab(1, 4, INK, 'codes of nine letters:');
  for i := 1 to 9 do
  begin
    Cellbox(2 + (i - 1) * 3, 6, 3, PEN, B[i]);
    Tag(3.2 + (i - 1) * 3, 7.4, PENCIL, C[i]);
  end;
  Lab(1, 9, PENCIL, 'the processor has no decimal numbers: these are only codes');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'The number appears when the program makes it, a digit at a time:');
  Lab(2, 13, PEN, 'digit = code - 30h            ''7'' is 37h: 37h - 30h = 7');
  Lab(2, 14, PEN, 'n = n * 10 + digit            the number so far, one place left');
  Lab(1, 16, INK, 'The program''s numbers are FIXED POINT, 1024 to the unit:');
  Lab(2, 18, PEN, '"-1.000000"   whole 1, fraction 0          ->  -1024');
  Lab(2, 19, PEN, '"0.800000"    800000 * 1024 / 1000000 = 819.2  ->  819');
  Lab(2, 20, PEN, '"0.250000"    250000 * 1024 / 1000000      ->  256');
  Lab(1, 21, PENCIL, 'rounded, not cut: half the divisor is added before DIV');
  if upto < 3 then Exit;

  Lab(1, 23, INK, 'A text file is for people, and costs the processor its digits.');
  Lab(1, 24, INK, 'Step 3''s picture is the other kind: its numbers ARE its bytes,');
  Lab(1, 25, INK, 'and DOS reads them into memory as they lie.');
  Lab(1, 28, REDPEN, 'The disk holds letters, not numbers.');
  Ring(1, 28, 18);
end;

{ ==========================================================================
   PAGE 6 - the materials. Two files, joined by names; Kd into the DAC.
   ========================================================================== }
procedure PageMaterials(upto: Integer);
begin
  Big(1, 1, INK, 'MATERIALS: THE MTL FILE');
  Lab(1, 3, INK, 'Step 2. The OBJ names a second file, and its faces name what');
  Lab(1, 4, INK, 'they are made of:');
  Box(1, 6, 17, 14, PENCIL);
  Lab(1, 6, PENCIL, ' COLOUR.OBJ');
  Lab(2, 8, PEN, 'mtllib COLOUR.MTL');
  Lab(2, 9, PEN, '...');
  Lab(2, 10, PEN, 'usemtl Red');
  Lab(2, 11, PEN, 'f 1 2 3');
  Lab(2, 12, PEN, 'f 1 3 4');
  Box(20, 6, 35, 14, PENCIL);
  Lab(20, 6, PENCIL, ' COLOUR.MTL');
  Lab(21, 8, PEN, 'newmtl Red');
  Lab(21, 9, PEN, 'Kd 0.8 0.08 0.06');
  Lab(21, 11, PEN, 'newmtl Blue');
  Lab(21, 12, PEN, 'Kd 0.08 0.25 0.85');
  Arrow(9.5, 10.5, 20.8, 8.5, REDPEN, True);
  if upto < 2 then Exit;

  Lab(1, 15, INK, 'usemtl holds for every face below it, to the next usemtl. The');
  Lab(1, 16, INK, 'two files are joined by NOTHING but the names: the reader keeps');
  Lab(1, 17, INK, 'the names it meets, reads the MTL after the OBJ, and matches them');
  Lab(1, 18, INK, 'byte by byte - REPE CMPSB.');
  Lab(2, 19, PENCIL, 'Kd is the colour. Blender writes more: Ka in shadow, Ks the');
  Lab(2, 20, PENCIL, 'shine, Ns how sharp, Ke a glow, Ni glass, d see-through, illum');
  Lab(2, 21, PENCIL, 'which lighting. This reader passes them over.');
  if upto < 3 then Exit;

  Lab(1, 23, INK, 'Kd is 0 to 1; the DAC takes 0 to 63. Each material gets its own');
  Lab(1, 24, INK, 'register, 224 and on, and a face is filled with that number:');
  Lab(2, 25, PEN, 'Red:  0.8 * 63 = 50    0.08 * 63 = 5    0.06 * 63 = 4');
  Lab(1, 28, REDPEN, 'Joined by nothing but the names.');
  Ring(1, 28, 16);
end;

{ ==========================================================================
   PAGE 7 - a picture on it. vt, the cross, v/vt.
   ========================================================================== }
procedure PagePicture(upto: Integer);
const
  { the picture: u 0..1 is x 2..14, v 0..1 is y 21..9 - three cells a face }
  X0 = 2; Y0 = 21; W = 12;
  { the 14 vt points, in faces: (u, v) * 4 }
  PU : array[1..14] of Integer = (0, 1, 2, 3, 4, 0, 1, 2, 3, 4, 1, 2, 1, 2);
  PV : array[1..14] of Integer = (1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 0, 0);
var n : Integer;
    s : string;
    x, y : Real;
begin
  Big(1, 1, INK, 'A PICTURE ON IT: vt');
  Lab(1, 3, INK, 'Step 3. vt is a point in a PICTURE: u across, v UP, 0 to 1 over');
  Lab(1, 4, INK, 'the whole picture, whatever its size. DICE.BMP is the die, unfolded:');
  Box(X0, Y0 - W, X0 + W, Y0, PENCIL);
  FBox(X0, Y0 - 6, X0 + 12, Y0 - 3, PAPER, PEN);
  Seg(X0 + 3, Y0 - 6, X0 + 3, Y0 - 3, PEN, False);
  Seg(X0 + 6, Y0 - 6, X0 + 6, Y0 - 3, PEN, False);
  Seg(X0 + 9, Y0 - 6, X0 + 9, Y0 - 3, PEN, False);
  Box(X0 + 3, Y0 - 9, X0 + 6, Y0 - 6, PEN);
  Box(X0 + 3, Y0 - 3, X0 + 6, Y0, PEN);
  Tag(X0 + 0.5, Y0 - 4.8, PEN, 'left');
  Tag(X0 + 3.4, Y0 - 4.8, PEN, 'front');
  Tag(X0 + 6.4, Y0 - 4.8, PEN, 'right');
  Tag(X0 + 9.5, Y0 - 4.8, PEN, 'back');
  Tag(X0 + 3.6, Y0 - 7.8, PEN, 'top');
  Tag(X0 + 3.2, Y0 - 1.8, PEN, 'bottom');
  Tag(X0 - 0.3, Y0 + 0.3, PENCIL, '0');
  Tag(X0 + W - 0.3, Y0 + 0.3, PENCIL, 'u 1');
  Tag(X0 - 1.4, Y0 - W - 0.3, PENCIL, 'v 1');
  if upto < 2 then Exit;

  for n := 1 to 14 do
  begin
    x := X0 + PU[n] * 3;
    y := Y0 - PV[n] * 3;
    Dot(x, y, REDPEN);
    Str(n, s);
    Tag(x + 0.2, y - 0.9, REDPEN, s);
  end;
  Lab(16, 7, INK, '14 points in the picture,');
  Lab(16, 8, INK, '8 corners in space: where');
  Lab(16, 9, INK, 'three faces meet at a corner,');
  Lab(16, 10, INK, 'the cross has them apart.');
  Lab(16, 12, INK, 'So a corner is TWO numbers:');
  Lab(17, 14, PEN, 'f 1/2 2/3 3/8');
  Lab(17, 15, PENCIL, '   v/vt');
  Lab(16, 17, PENCIL, 'v/vt/vn adds a normal;');
  Lab(16, 18, PENCIL, 'v//vn has no picture point');
  if upto < 3 then Exit;

  Lab(1, 23, INK, 'map_Kd DICE.BMP, in the MTL, names the picture. A BMP keeps its');
  Lab(1, 24, INK, 'rows BOTTOM FIRST - the same way up as v - so the row of a texel is');
  Lab(1, 25, INK, 'v * the height, as the rows come. 128 x 128, 16 colours, DAC 0..15.');
  Lab(1, 28, REDPEN, 'A corner is two numbers: v/vt.');
  Ring(1, 28, 15);
end;

{ ==========================================================================
   PAGE 8 - affine. u and v move evenly along the row; the diagonal bends.
   ========================================================================== }
procedure PageAffine(upto: Integer);
var i : Integer;
    c : Real;
  { a face leaning away, on the paper: the bottom 10 cells wide, the top
    6, 6 cells high. (x, y) of the point (u, v) of the face, by the two
    triangles - affine - or straight, as the eye sees it. }
  procedure Face(ox, oy: Real);
  begin
    Seg(ox, oy, ox + 10, oy, PEN, False);
    Seg(ox + 10, oy, ox + 8, oy - 6, PEN, False);
    Seg(ox + 8, oy - 6, ox + 2, oy - 6, PEN, False);
    Seg(ox + 2, oy - 6, ox, oy, PEN, False);
  end;
begin
  Big(1, 1, INK, 'AFFINE: EVENLY ON THE SCREEN');
  Lab(1, 3, INK, 'Each corner of a triangle has its (u, v). Down the edges, and then');
  Lab(1, 4, INK, 'along every row, u and v move EVENLY; each pixel takes the');
  Lab(1, 5, INK, 'picture''s pixel - the TEXEL - at (u, v):');
  Lab(2, 7, PEN, 'du = (u right - u left) / (x right - x left)       dv the same');
  Lab(2, 8, PEN, 'pixel = texel[(v >> 16) * 128 + (u >> 16)];  u += du;  v += dv;');
  if upto < 2 then Exit;

  { left: the lines of u = 1/4, 1/2, 3/4 as the eye sees them - straight }
  Face(2, 18);
  for i := 1 to 3 do
  begin
    c := i / 4;
    Seg(2 + 10 * c, 18, 2 + 2 + 6 * c, 12, GREEN, False);
  end;
  Tag(2, 19, GREEN, 'as the eye sees it');
  { right: by the two triangles. Below the diagonal (0,0)-(1,1) the point
    is (10u - 2v, 6v); above it (6u + 2v, 6v). The line u = c bends where
    it crosses the diagonal, at v = c. }
  Face(20, 18);
  Seg(20, 18, 28, 12, PENCIL, True);
  for i := 1 to 3 do
  begin
    c := i / 4;
    Seg(20 + 10 * c, 18, 20 + 8 * c, 18 - 6 * c, REDPEN, False);
    Seg(20 + 8 * c, 18 - 6 * c, 20 + 6 * c + 2, 12, REDPEN, False);
  end;
  Tag(20, 19, REDPEN, 'affine: bent at the diagonal');
  if upto < 3 then Exit;

  Lab(1, 21, INK, 'Evenly on the screen is not evenly on a face that leans away:');
  Lab(1, 22, INK, 'its far half is smaller on the screen than its near half. Up');
  Lab(1, 23, INK, 'close, the two triangles of a square bend the picture where they');
  Lab(1, 24, INK, 'meet. The cure divides by the distance at every pixel - the');
  Lab(1, 25, INK, 'PERSPECTIVE-CORRECT mapping. Another lesson.');
  Lab(1, 28, REDPEN, 'Affine: straight lines bend at the diagonal.');
  Ring(1, 28, 22);
end;
