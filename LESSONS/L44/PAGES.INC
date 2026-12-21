{ ==========================================================================
   OBJ - small things the pages share, and pages 1-4.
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
   PAGE 1 - an OBJ file is text. The words a line can begin with.
   ========================================================================== }
procedure PageFile(upto: Integer);
begin
  Big(1, 1, INK, 'AN OBJ FILE IS TEXT');
  Lab(1, 3, REDPEN, 'Lesson 2C: the Wavefront OBJ file - a cube, its colours, a picture.');
  Lab(1, 5, INK, 'Wavefront''s OBJ keeps a 3D model as plain text, a line a thing.');
  Lab(1, 6, INK, 'Blender writes it, and so do most modelling programs. The first');
  Lab(1, 7, INK, 'word of a line says what the line is:');
  Lab(2, 9, PEN, 'v  x y z         a corner - a VERTEX                 step 1');
  Lab(2, 10, PEN, 'f  1 2 3 ...     a face: its corners, by number      step 1');
  Lab(2, 11, PEN, 'mtllib / usemtl  the materials'' file, and which one  step 2');
  Lab(2, 12, PEN, 'vt u v           a point in a PICTURE                step 3');
  Lab(2, 13, PENCIL, 'vn x y z         a NORMAL: which way a surface faces');
  Lab(2, 14, PENCIL, 'o  g  s          an object''s name, a group, smoothing');
  Lab(2, 15, PENCIL, '#                a comment');
  if upto < 2 then Exit;

  Lab(1, 17, INK, 'Its companion, the MTL file, describes the materials: colours,');
  Lab(1, 18, INK, 'shine, the pictures. Both are described by Wavefront''s own pages,');
  Lab(1, 19, INK, 'kept by Paul Bourke:');
  Lab(2, 21, GREEN, 'paulbourke.net/dataformats/obj/');
  Lab(2, 22, GREEN, 'paulbourke.net/dataformats/mtl/');
  if upto < 3 then Exit;

  Lab(1, 24, INK, 'This lesson''s reader takes the blue lines, and passes the');
  Lab(1, 25, INK, 'grey ones over - as every reader does with what it does not need.');
  Lab(1, 28, REDPEN, 'A reader takes what it knows, and skips the rest.');
  Ring(1, 28, 25);
end;

{ ==========================================================================
   PAGE 2 - the first table: v. The cube, its corners numbered from one.
   ========================================================================== }
procedure PageCorners(upto: Integer);
const
  { the cube on the paper: the front square and the back one, behind
    and up to the right. Corner n is at (PX[n], PY[n]), in cells. }
  PX : array[1..8] of Real = (3, 10, 10, 3, 6.5, 13.5, 13.5, 6.5);
  PY : array[1..8] of Real = (18, 18, 11, 11, 15, 15, 8, 8);
var n : Integer;
    s : string;
begin
  Big(1, 1, INK, 'THE FIRST TABLE: v');
  Lab(1, 3, INK, 'A cube of side 2, its middle at nought: every corner is 1 or -1');
  Lab(1, 4, INK, 'on each axis. Y is up, and Z comes towards you, as Blender has it.');
  { the edges: the three that meet at corner 5 are behind }
  Seg(PX[1], PY[1], PX[2], PY[2], PEN, False);
  Seg(PX[2], PY[2], PX[3], PY[3], PEN, False);
  Seg(PX[3], PY[3], PX[4], PY[4], PEN, False);
  Seg(PX[4], PY[4], PX[1], PY[1], PEN, False);
  Seg(PX[4], PY[4], PX[8], PY[8], PEN, False);
  Seg(PX[3], PY[3], PX[7], PY[7], PEN, False);
  Seg(PX[2], PY[2], PX[6], PY[6], PEN, False);
  Seg(PX[8], PY[8], PX[7], PY[7], PEN, False);
  Seg(PX[7], PY[7], PX[6], PY[6], PEN, False);
  Seg(PX[1], PY[1], PX[5], PY[5], PENCIL, True);
  Seg(PX[5], PY[5], PX[6], PY[6], PENCIL, True);
  Seg(PX[5], PY[5], PX[8], PY[8], PENCIL, True);
  for n := 1 to 8 do
  begin
    Dot(PX[n], PY[n], INK);
    Str(n, s);
    Tag(PX[n] - 0.9, PY[n] - 0.9, INK, s);
  end;
  { the axes, in pencil, at the bottom left }
  { the back square is up and to the right, so towards you is down
    and to the left }
  Arrow(2.5, 21, 5.5, 21, PENCIL, False);   Tag(5.8, 20.7, PENCIL, 'x');
  Arrow(2.5, 21, 2.5, 18.5, PENCIL, False); Tag(1.9, 18.2, PENCIL, 'y');
  Arrow(2.5, 21, 1.2, 22.3, PENCIL, False);
  Tag(2.2, 22.1, PENCIL, 'z: towards you');
  if upto < 2 then Exit;

  Lab(18, 7, INK, 'The file, in the order');
  Lab(18, 8, INK, 'the corners were written:');
  Lab(19, 10, PEN, '1  v  -1  -1   1');
  Lab(19, 11, PEN, '2  v   1  -1   1');
  Lab(19, 12, PEN, '3  v   1   1   1');
  Lab(19, 13, PEN, '4  v  -1   1   1');
  Lab(19, 14, PEN, '5  v  -1  -1  -1');
  Lab(19, 15, PEN, '6  v   1  -1  -1');
  Lab(19, 16, PEN, '7  v   1   1  -1');
  Lab(19, 17, PEN, '8  v  -1   1  -1');
  Lab(18, 18, PENCIL, 'the file writes -1.000000');
  if upto < 3 then Exit;

  Lab(1, 24, INK, 'Nothing in the file says "corner 3". The number is the line''s');
  Lab(1, 25, INK, 'place among the v lines: the reader counts them as they come.');
  Lab(1, 28, REDPEN, 'Numbered from ONE, in the order they come.');
  Ring(1, 28, 21);
end;

{ ==========================================================================
   PAGE 3 - the second table: f. Two tables, not packing.
   ========================================================================== }
procedure PageFaces(upto: Integer);
begin
  Big(1, 1, INK, 'THE SECOND TABLE: f');
  Lab(1, 3, INK, 'A face names its corners by those numbers. Twelve triangles,');
  Lab(1, 4, INK, 'two a side:');
  Lab(2, 6, PEN, 'f 1 2 3   f 1 3 4     front     f 5 1 4   f 5 4 8     left');
  Lab(2, 7, PEN, 'f 2 6 7   f 2 7 3     right     f 4 3 7   f 4 7 8     top');
  Lab(2, 8, PEN, 'f 6 5 8   f 6 8 7     back      f 5 6 2   f 5 2 1     bottom');
  { the front face: its square and the diagonal the two triangles share }
  Seg(4, 18, 11, 18, PEN, False);
  Seg(11, 18, 11, 11, PEN, False);
  Seg(11, 11, 4, 11, PEN, False);
  Seg(4, 11, 4, 18, PEN, False);
  Seg(4, 18, 11, 11, PEN, False);
  Dot(4, 18, INK);   Tag(3, 18.3, INK, '1');
  Dot(11, 18, INK);  Tag(11.4, 18.3, INK, '2');
  Dot(11, 11, INK);  Tag(11.4, 10.2, INK, '3');
  Dot(4, 11, INK);   Tag(3, 10.2, INK, '4');
  Tag(7.8, 16, PENCIL, '1 2 3');
  Tag(5, 12.5, PENCIL, '1 3 4');
  if upto < 2 then Exit;

  Lab(14, 11, INK, '12 triangles x 3 corners = 36 corners');
  Lab(14, 12, INK, 'and only 8 points among them.');
  Lab(14, 14, PENCIL, 'each corner written out whole:');
  Lab(15, 15, PENCIL, '36 x 3 = 108 numbers');
  Lab(14, 16, PEN, 'two tables:');
  Lab(15, 17, PEN, '8 x 3 = 24 numbers, and 36 corners');
  Lab(15, 18, PEN, 'that are only numbers of lines');
  if upto < 3 then Exit;

  Lab(1, 21, INK, 'That is the whole trick - and it is not an archive. Nothing is');
  Lab(1, 22, INK, 'packed: nothing is REPEATED. A point is written once and named');
  Lab(1, 23, INK, 'by its number: an INDEX. A video card draws from the same pair,');
  Lab(1, 24, INK, 'a vertex buffer and an index buffer; lesson 1E''s hangar did too.');
  Lab(1, 25, PENCIL, 'And the reader cannot draw a face before it has read its points.');
  Lab(1, 28, REDPEN, 'Every point once; the faces count.');
  Ring(1, 28, 17);
end;

{ ==========================================================================
   PAGE 4 - squares and any shape, the fan, and which side is the front.
   ========================================================================== }
procedure PageShape(upto: Integer);
begin
  Big(1, 1, INK, 'SQUARES, AND ANY SHAPE');
  Lab(1, 3, INK, 'Our cube is triangles. Blender writes SQUARES - QUADS - and the');
  Lab(1, 4, INK, 'format takes any number of corners: a polygon, an N-GON.');
  Lab(2, 6, PEN, 'f 1 2 3 4         a quad');
  Lab(2, 7, PEN, 'f 1 2 3 4 5       a five-sided face');
  { a pentagon, fanned from its first corner }
  Seg(4, 18, 10, 18, PEN, False);
  Seg(10, 18, 12, 13, PEN, False);
  Seg(12, 13, 7, 10, PEN, False);
  Seg(7, 10, 2, 13, PEN, False);
  Seg(2, 13, 4, 18, PEN, False);
  Dot(4, 18, INK);   Tag(3, 18.3, INK, '1');
  Dot(10, 18, INK);  Tag(10.4, 18.3, INK, '2');
  Dot(12, 13, INK);  Tag(12.4, 12.6, INK, '3');
  Dot(7, 10, INK);   Tag(7, 9, INK, '4');
  Dot(2, 13, INK);   Tag(1, 12.6, INK, '5');
  if upto < 2 then Exit;

  Seg(4, 18, 12, 13, REDPEN, True);
  Seg(4, 18, 7, 10, REDPEN, True);
  Lab(15, 10, INK, 'The reader cuts it into a FAN of');
  Lab(15, 11, INK, 'triangles from its first corner:');
  Lab(16, 13, PEN, '1 2 3    1 3 4    1 4 5');
  Lab(15, 15, PENCIL, 'right for a face that is FLAT and');
  Lab(15, 16, PENCIL, 'CONVEX - what modelling programs');
  Lab(15, 17, PENCIL, 'export. A dent in it, and the fan');
  Lab(15, 18, PENCIL, 'crosses outside.');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'And the ORDER of the corners says which side is the front: seen');
  Lab(1, 21, INK, 'from outside the model, they go round COUNTER-CLOCKWISE. Turned');
  Lab(1, 22, INK, 'over, the same face goes round clockwise - and so a program knows');
  Lab(1, 23, INK, 'it is looking at a face''s back.');
  Lab(2, 25, PENCIL, 'a number below nought counts from the end: f -3 -2 -1 is the');
  Lab(2, 26, PENCIL, 'last three corners read so far');
  Lab(1, 28, REDPEN, 'Seen from outside: counter-clockwise.');
  Ring(1, 28, 18);
end;
