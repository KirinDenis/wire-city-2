{ ==========================================================================
   THE COCKPIT - small things the pages share, and pages 1-3.
   ========================================================================== }

{ a line, in cells: solid, or dashed for what is not drawn }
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

{ hatching, in pencil: what is never drawn }
procedure Hatch(u1, v1, u2, v2: Real);
var x : Integer;
begin
  SetColor(PENCIL);
  x := CX(u1);
  while x < CX(u2) do
  begin
    Line(x, CY(v1), x + 8, CY(v2));
    Inc(x, 12);
  end;
end;

{ THE SKIN, small: 320 x 200 drawn in cells from (u, v), s cells to 100
  pixels. The canopy's bar, two struts, the panel with three screens. }
procedure Skin(u, v, s: Real);
  function SX(px: Real): Real; begin SX := u + px * s / 100; end;
  function SY(py: Real): Real; begin SY := v + py * s / 100; end;
begin
  FBox(SX(0), SY(0), SX(320), SY(200), WINCOL, PENCIL);       { the window }
  FBox(SX(90), SY(0), SX(230), SY(14), SKINC, SKINC);          { the bar    }
  SetColor(SKINC);
  SetLineStyle(SolidLn, 0, ThickWidth);
  Line(CX(SX(72)), CY(SY(14)), CX(SX(104)), CY(SY(118)));      { struts     }
  Line(CX(SX(248)), CY(SY(14)), CX(SX(216)), CY(SY(118)));
  Line(CX(SX(0)), CY(SY(26)), CX(SX(72)), CY(SY(14)));
  Line(CX(SX(320)), CY(SY(26)), CX(SX(248)), CY(SY(14)));
  SetLineStyle(SolidLn, 0, NormWidth);
  FBox(SX(0), SY(118), SX(320), SY(200), SKINC, SKINC);        { the panel  }
  FBox(SX(50), SY(126), SX(104), SY(176), PAPER, PENCIL);      { screens    }
  FBox(SX(131), SY(129), SX(185), SY(178), PAPER, PENCIL);
  FBox(SX(213), SY(126), SX(267), SY(176), PAPER, PENCIL);
  Box(SX(0), SY(0), SX(320), SY(200), PEN);
end;

{ ==========================================================================
   PAGE 1 - the cockpit is a picture: COCKPIT.BMP, its header, its colours.
   ========================================================================== }
procedure PagePicture(upto: Integer);
begin
  Big(1, 1, INK, 'THE COCKPIT IS A PICTURE');
  Lab(1, 3, REDPEN, 'Lesson 2E: the cockpit - a skin, places, and a mask.');
  Lab(1, 5, INK, 'OWL FLY III''s cockpit, as one file beside the game: COCKPIT.BMP,');
  Lab(1, 6, INK, '320 x 200, a byte a pixel - the size of lesson 2B''s glass.');
  Skin(1, 8, 4);
  Arrow(9, 18.5, 7, 10.5, REDPEN, False);
  Lab(6, 18, REDPEN, 'colour 0: the window');
  Lab(16, 8, PENCIL, 'at   in the file');
  Lab(16, 9, PEN,    ' 0   BM');
  Lab(16, 10, PEN,   '10   the pixels start: 1078');
  Lab(16, 11, PEN,   '18   320 across');
  Lab(16, 12, PEN,   '22   200 down, the bottom row first');
  Lab(16, 13, PEN,   '28   8 bits a pixel');
  Lab(16, 14, PEN,   '54   the colours: blue green red 0');
  Lab(16, 16, GREEN, 'The host carries it up with the');
  Lab(16, 17, GREEN, 'aeroplanes'' files, as it lies.');
  if upto < 2 then Exit;

  Lab(1, 20, INK, 'TOOLS\SkinBmp, in C#, made it from OWL FLY III''s own panel: 63');
  Lab(1, 21, INK, 'colours cut to 24, weighed by how many pixels each one paints.');
  Lab(1, 22, PENCIL, 'They go to DAC 232..255: the hangar gave up six of its 34 paints,');
  Lab(1, 23, PENCIL, 'and the five aeroplanes need 19.');
  if upto < 3 then Exit;

  Lab(1, 25, GREEN, 'Repaint it in any editor that keeps 256 colours: it flies as painted.');
  Lab(1, 27, REDPEN, 'Colour nought is the window.');
  Ring(1, 27, 14);
end;

{ ==========================================================================
   PAGE 2 - three layers: the world, the glass, the skin on the glass.
   ========================================================================== }
procedure PageLayers(upto: Integer);
begin
  Big(1, 1, INK, 'THREE LAYERS');
  Lab(1, 3, INK, 'Lesson 2B drew two: the world, 640 x 480 - the ground and the');
  Lab(1, 4, INK, 'traffic - and the glass, 320 x 200, the HUD, doubled onto it.');
  FBox(1, 6, 11, 13.5, WINCOL, PEN);
  Lab(2, 6, PEN, 'the world');
  Lab(2, 7, PENCIL, '640 x 480');
  Box(13, 6, 21, 11, PEN);
  Lab(14, 6, PEN, 'the glass');
  Lab(14, 7, PENCIL, '320 x 200');
  Lab(14, 9, PEN, '-+-  the HUD');
  Skin(23, 6, 2.5);
  Tag(23, 11.7, PEN, 'the skin');
  Arrow(23, 8.5, 21, 8.5, REDPEN, True);
  Arrow(13, 10, 11, 10, PEN, True);
  Lab(9, 14, GREEN, 'twice the size, 40 rows down');
  if upto < 2 then Exit;

  Lab(1, 16, INK, 'The skin goes onto the glass after the HUD. Where it is not 0, it');
  Lab(1, 17, INK, 'covers; where it is 0, the HUD and the world show through.');
  Lab(2, 19, PEN, 'if (skin[(199 - y) * 320 + x] != 0)  glass[y * 320 + x] = it');
  Lab(1, 20, PENCIL, 'A BMP keeps its rows bottom first: row y is (199 - y) of the file.');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'The glass is 400 rows of the 480. Above it the canopy goes on up,');
  Lab(1, 23, INK, 'below it the panel goes on down: forty rows each, in the edge');
  Lab(1, 24, INK, 'row''s commonest colour.');
  Lab(1, 27, REDPEN, 'The skin covers; the window lets the world through.');
  Ring(1, 27, 26);
end;

{ ==========================================================================
   PAGE 3 - the mask: the world is drawn only down to the window's last row.
   ========================================================================== }
procedure PageMask(upto: Integer);
begin
  Big(1, 1, INK, 'THE MASK');
  Lab(1, 3, INK, 'OWL FLY III drew the whole world and then painted the panel over');
  Lab(1, 4, INK, 'it: every row under the dash filled, and then hidden.');
  { the screen, 480 rows: 1 cell = 32 rows }
  FBox(2, 6, 12, 15.28, WINCOL, PEN);
  Seg(2, 15.28, 12, 15.28, REDPEN, False);
  FBox(2, 15.28, 12, 21, PAPER, PEN);
  Hatch(2, 15.28, 12, 21);
  Tag(12.4, 5.8, PENCIL, 'row 0');
  Tag(12.4, 15.0, REDPEN, 'row 297');
  Tag(12.4, 20.7, PENCIL, 'row 479');
  Tag(3, 10, PEN, 'drawn');
  if upto < 2 then Exit;

  Lab(17, 6, INK, 'Here the skin is read once, for');
  Lab(17, 7, INK, 'the last row with any window in');
  Lab(17, 8, INK, 'it: row 128 of the skin -');
  Lab(18, 10, PEN, '40 + 2 * 128 + 1 = 297');
  Lab(17, 12, INK, 'The fillers stop there: wymax.');
  Lab(17, 13, INK, 'The lines too: clipy1.');
  Lab(18, 15, PEN, 'SCANPOLY  GTRI  TROWS:');
  Lab(18, 16, PEN, 'if (y > wymax) stop');
  Tag(3, 17.8, PENCIL, 'never drawn');
  if upto < 3 then Exit;

  Lab(1, 23, INK, 'This lesson''s physical fact: what is not drawn costs nothing.');
  Lab(1, 24, INK, '182 of the 480 rows - 38 per cent - are never filled at all.');
  Lab(1, 27, REDPEN, 'Not drawn is the fastest.');
  Ring(1, 27, 13);
end;
