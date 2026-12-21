{ ==========================================================================
   THE AEROPLANES - small things the pages share, and pages 1-4.
   ========================================================================== }

{ a box with a word in the middle of it: a byte, a field }
procedure Cellbox(u, v, w: Real; c: Integer; s: string);
begin
  Box(u, v, u + w, v + 1, c);
  SetTextStyle(DefaultFont, HorizDir, 1);
  SetTextJustify(CenterText, CenterText);
  SetColor(c);
  OutTextXY(CX(u + w / 2), CY(v + 0.5) + 1, s);
  SetTextJustify(LeftText, TopText);
end;

{ a line, in cells: solid, or dashed for what is behind }
procedure Seg(x1, y1, x2, y2: Real; c: Integer; dashed: Boolean);
begin
  SetColor(c);
  if dashed then SetLineStyle(DashedLn, 0, NormWidth)
            else SetLineStyle(SolidLn, 0, NormWidth);
  Line(CX(x1), CY(y1), CX(x2), CY(y2));
  SetLineStyle(SolidLn, 0, NormWidth);
end;

{ a word at a point given in cells, not on the grid's rows }
procedure Tag(x, y: Real; c: Integer; s: string);
begin
  SetTextStyle(DefaultFont, HorizDir, 1);
  SetTextJustify(LeftText, TopText);
  SetColor(c);
  OutTextXY(CX(x), CY(y), s);
end;

{ a dot: a corner }
procedure Dot(x, y: Real; c: Integer);
begin
  SetColor(c);
  SetFillStyle(SolidFill, c);
  FillEllipse(CX(x), CY(y), 3, 3);
end;

{ ==========================================================================
   PAGE 1 - five aeroplanes of text: what the files are, and who wrote them.
   ========================================================================== }
procedure PageFive(upto: Integer);
begin
  Big(1, 1, INK, 'FIVE AEROPLANES OF TEXT');
  Lab(1, 3, REDPEN, 'Lesson 2D: the aeroplanes from OBJ files - the traffic, as text.');
  Lab(1, 5, INK, 'Lesson 2C read a cube. The same reader, in 32 bits, now reads the');
  Lab(1, 6, INK, 'five aeroplanes of the traffic - each an OBJ and its MTL:');
  Lab(2, 8, PENCIL, 'file             v      f    triangles    across');
  Lab(2, 9, PEN,    'FIGHTER.OBJ     173    156      298       10.6 m');
  Lab(2, 10, PEN,   'BOMBER.OBJ      230    203      404         22 m');
  Lab(2, 11, PEN,   'PICKET.OBJ      286    257      504         29 m');
  Lab(2, 12, PEN,   'TRANSPRT.OBJ    316    307      568         40 m');
  Lab(2, 13, PEN,   'TANKER.OBJ      267    238      474         40 m');
  if upto < 2 then Exit;

  Lab(1, 15, INK, 'A program of ours writes them - TOOLS\PlaneGen, in C#: a body is');
  Lab(1, 16, INK, 'rings of corners, a wing an aerofoil of six points. Metres; y up;');
  Lab(1, 17, INK, 'the nose towards -z - exactly as Blender exports.');
  Lab(1, 19, PENCIL, 'Most faces are squares, a few have more corners: lesson 2C''s fan');
  Lab(1, 20, PENCIL, 'cuts them all into triangles.');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'So a model made in Blender and saved as FIGHTER.OBJ beside the');
  Lab(1, 23, INK, 'game flies in the fighter''s place. A file that is not there: that');
  Lab(1, 24, INK, 'type keeps lesson 1E''s table of thirteen corners.');
  Lab(1, 27, REDPEN, 'Make it in a modeller; the game reads it.');
  Ring(1, 27, 21);
end;

{ ==========================================================================
   PAGE 2 - the host carries the files up as letters; HDir says where.
   ========================================================================== }
procedure PageHost(upto: Integer);
begin
  Big(1, 1, INK, 'THE HOST CARRIES LETTERS');
  Lab(1, 3, INK, 'Real mode reads the files, before the game starts. It does not look');
  Lab(1, 4, INK, 'inside them: they go up as they lie on the disk, letters and all.');
  Box(1, 6, 9, 9, PEN);
  Lab(2, 6, PEN, 'the disk');
  Lab(2, 7, PEN, 'FIGHTER.OBJ');
  Lab(2, 8, PENCIL, '... ten files');
  Box(13, 6, 21, 9, GREEN);
  Lab(14, 6, GREEN, 'TBuf: 16K');
  Lab(14, 7, GREEN, 'under 1 MB');
  Lab(14, 8, GREEN, 'the host''s');
  Box(25, 6, 35, 13, PEN);
  Lab(26, 6, PEN, 'the hangar');
  Lab(26, 7, PEN, 'above 1 MB');
  Lab(26, 9, PENCIL, '0    HDir');
  Lab(26, 10, PENCIL, '128  the files');
  Lab(26, 11, PENCIL, '256K corners');
  Lab(26, 12, PENCIL, '320K triangles');
  Arrow(9, 7.5, 13, 7.5, PEN, True);
  Arrow(21, 7.5, 25, 7.5, PEN, True);
  Lab(9, 9, GREEN, 'DOS 3Fh');
  Lab(9, 10, PENCIL, '16K a go');
  Lab(21, 9, GREEN, 'HIMEM');
  Lab(21, 10, PENCIL, '0Bh');
  if upto < 2 then Exit;

  Lab(1, 15, INK, 'At the hangar''s first bytes, HDir: eight bytes a file - where it');
  Lab(1, 16, INK, 'starts, and how long it is. Each starts on a sixteen-byte mark.');
  Lab(2, 18, PENCIL, 'file            where    how long');
  Lab(2, 19, PEN,    'FIGHTER.OBJ       128        6545');
  Lab(2, 20, PEN,    'FIGHTER.MTL      6688         211');
  Lab(2, 21, PEN,    'BOMBER.OBJ       6912        8820');
  Lab(2, 22, PENCIL, '...   a file that is not there: nought long');
  if upto < 3 then Exit;

  Lab(1, 24, INK, 'The game reads the letters itself, at its first frame, in 32 bits:');
  Lab(1, 25, INK, 'lesson 2C''s reader, with all of HIMEM''s to write its tables into.');
  Lab(1, 27, REDPEN, 'The host carries; the game reads.');
  Ring(1, 27, 17);
end;

{ ==========================================================================
   PAGE 3 - metres into sixteenths, z turned round, and the tables.
   ========================================================================== }
procedure PageMetres(upto: Integer);
begin
  Big(1, 1, INK, 'METRES INTO THE GAME');
  Lab(1, 3, INK, 'The first corner of FIGHTER.OBJ - the tip of its nose:');
  Lab(2, 5, PEN, 'v  0.000  -0.050  -7.600');
  Lab(1, 7, INK, 'Blender''s numbers are metres. The game''s unit is 0.4 m, and a');
  Lab(1, 8, INK, 'corner is kept in sixteenths of it: 2.5 units a metre, 16');
  Lab(1, 9, INK, 'sixteenths a unit - times 40.');
  Lab(2, 11, PEN, 'x    0.000 * 40  =     0');
  Lab(2, 12, PEN, 'y   -0.050 * 40  =    -2');
  Lab(2, 13, PEN, 'z   -7.600 * 40  =  -304');
  if upto < 2 then Exit;

  Lab(15, 13, REDPEN, 'turned round: +304');
  Lab(1, 15, INK, 'And z is turned round. In the OBJ the nose looks to -z; in the');
  Lab(1, 16, INK, 'game +z is north, where an aeroplane of heading nought flies.');
  Lab(1, 17, PENCIL, 'Turning one axis is a mirror: every face''s corners go round the');
  Lab(1, 18, PENCIL, 'other way too. The next page pays for that.');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'The tables, above 1 MB: the corners at 256K, three words each;');
  Lab(1, 21, INK, 'the triangles at 320K, twenty four bytes each:');
  Cellbox(2, 22.5, 2, PEN, 'a');
  Cellbox(4, 22.5, 2, PEN, 'b');
  Cellbox(6, 22.5, 2, PEN, 'c');
  Cellbox(8, 22.5, 1, PENCIL, '0');
  Cellbox(9, 22.5, 1, PEN, 'p');
  Cellbox(10, 22.5, 1, PEN, 'x');
  Cellbox(11, 22.5, 1, PEN, 'y');
  Cellbox(12, 22.5, 1, PEN, 'z');
  Cellbox(13, 22.5, 1, PENCIL, '0');
  Cellbox(14, 22.5, 12, PENCIL, 'u v: noughts');
  Lab(2, 24, PENCIL, 'three corners');
  Lab(9, 25, PENCIL, 'paint, normal');
  Lab(16, 24, PENCIL, 'where a picture would go');
  Lab(1, 27, REDPEN, 'Times 40, and z turned round.');
  Ring(1, 27, 15);
end;

{ ==========================================================================
   PAGE 4 - a face's normal: two edges, crossed; then 127 long.
   ========================================================================== }
procedure PageNormal(upto: Integer);
begin
  Big(1, 1, INK, 'WHICH WAY A FACE LOOKS');
  Lab(1, 3, INK, 'The sun lights a face by which way it looks: its NORMAL, an arrow');
  Lab(1, 4, INK, 'square to it. An OBJ may carry them in vn lines; ours does not');
  Lab(1, 5, INK, 'trust them to be there, and makes its own from the corners.');
  { a triangle lying on the floor, seen from above and in front }
  Seg(3, 20, 14, 20, PENCIL, False);
  Seg(14, 20, 10, 15, PENCIL, False);
  Seg(10, 15, 3, 20, PENCIL, False);
  Dot(3, 20, INK);   Tag(2.2, 20.4, INK, 'A');
  Dot(14, 20, INK);  Tag(14.4, 20.4, INK, 'B');
  Dot(10, 15, INK);  Tag(10.4, 14.2, INK, 'C');
  Arrow(3, 20, 13.6, 20, PEN, True);
  Arrow(3, 20, 9.7, 15.2, PEN, True);
  Tag(6.5, 20.6, PEN, 'u = B - A');
  Tag(2.3, 16.6, PEN, 'v = C - A');
  if upto < 2 then Exit;

  Arrow(9, 18.3, 9, 9, PEN, True);
  Tag(9.5, 9.2, PEN, 'n');
  Lab(17, 8, INK, 'Two edges, crossed:');
  Lab(18, 10, PEN, 'nx = vy uz - vz uy');
  Lab(18, 11, PEN, 'ny = vz ux - vx uz');
  Lab(18, 12, PEN, 'nz = vx uy - vy ux');
  Lab(17, 14, PENCIL, 'square to both edges.');
  Lab(17, 15, PENCIL, 'v x u, not u x v: page 3''s');
  Lab(17, 16, PENCIL, 'mirror turned the corners');
  Lab(17, 17, PENCIL, 'round.');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'Then its length, by a square root taken a bit at a time, and');
  Lab(1, 23, INK, 'n * 127 / |n|: three signed bytes, 127 long, in the triangle.');
  Lab(1, 24, PENCIL, 'Once, when the files are read - never again in the flight.');
  Lab(1, 27, REDPEN, 'Two edges, crossed: the face''s normal.');
  Ring(1, 27, 19);
end;
