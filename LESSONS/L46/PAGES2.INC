{ ==========================================================================
   THE COCKPIT - pages 4-6.
   ========================================================================== }

{ ==========================================================================
   PAGE 4 - the eye in the window: straight ahead moves from 240 to 178.
   ========================================================================== }
procedure PageEye(upto: Integer);
begin
  Big(1, 1, INK, 'THE EYE IN THE WINDOW');
  Lab(1, 3, INK, 'Straight ahead was the screen''s middle: row 240. Behind the');
  Lab(1, 4, INK, 'panel the pilot looks out of the window, and the window is high.');
  Skin(2, 6, 4);
  { 1 cell = 25 skin pixels; glass row 100 and row 69 }
  Seg(2, 10, 14.8, 10, PENCIL, True);
  Tag(15.2, 9.7, PENCIL, 'row 100 of the glass: 240');
  Seg(2, 8.76, 14.8, 8.76, REDPEN, False);
  Tag(15.2, 8.46, REDPEN, 'row 69: 40 + 2 * 69 = 178');
  if upto < 2 then Exit;

  Lab(1, 16, INK, 'Row 69 is OWL FLY III''s own number for its window, PZGLASSC. One');
  Lab(1, 17, INK, 'word holds it, horiz, and every projection adds it:');
  Lab(2, 19, PEN, 'sy = horiz - y * 440 / z         horiz = 178, not 240');
  Lab(1, 20, PENCIL, 'The whole world moves up 62 rows, and the panel hides less of it.');
  if upto < 3 then Exit;

  Lab(1, 22, GREEN, 'The gunsight, the horizon line, the ladder and the path marker');
  Lab(1, 23, GREEN, 'move with it: row 100 of the glass becomes 69 (gcy).');
  Lab(1, 27, REDPEN, 'The eye looks out of the window.');
  Ring(1, 27, 16);
end;

{ ==========================================================================
   PAGE 5 - the places: where the picture leaves room for the instruments.
   ========================================================================== }
procedure PagePlaces(upto: Integer);
  { the panel: skin x / 10 cells across from column 2, (y - 120) / 8 down
    from row 5 }
  function PX(x: Real): Real; begin PX := 2 + x / 10; end;
  function PY(y: Real): Real; begin PY := 5 + (y - 120) / 8; end;
begin
  Big(1, 1, INK, 'PLACES FOR THE INSTRUMENTS');
  Lab(1, 3, INK, 'The picture leaves room: three dark screens, a strip, two plates.');
  FBox(PX(0), PY(120), PX(320), PY(200), SKINC, PEN);
  FBox(PX(50), PY(126), PX(104), PY(176), PAPER, PEN);
  FBox(PX(131), PY(129), PX(185), PY(178), PAPER, PEN);
  FBox(PX(213), PY(126), PX(267), PY(176), PAPER, PEN);
  FBox(PX(124), PY(192), PX(195), PY(199), PAPER, PEN);
  FBox(PX(12), PY(128), PX(32), PY(178), PAPER, PEN);
  FBox(PX(287), PY(128), PX(308), PY(178), PAPER, PEN);
  FBox(PX(35), PY(152), PX(40), PY(177), PAPER, PEN);
  Tag(PX(55), PY(130), PEN, 'radar');
  Tag(PX(140), PY(133), PEN, 'map');
  Tag(PX(218), PY(130), PEN, 'status');
  Tag(PX(13), PY(130), PEN, 'L');
  Tag(PX(289), PY(130), PEN, 'L');
  Tag(PX(126), PY(193.5), PEN, 'S A N H');
  Tag(PX(270), PY(190), PENCIL, '320 x 200');
  if upto < 2 then Exit;

  Lab(1, 16, INK, 'OWL FLY III keeps them as numbers, PANELZO.INC - the radar at');
  Lab(1, 17, INK, '50..104 x 126..176. Every frame the instruments are drawn over');
  Lab(1, 18, INK, 'the skin with this course''s own pens, in ten spare DAC registers:');
  Lab(2, 20, PEN, 'S A N H   speed, height, km to the airfield, heading');
  Lab(2, 21, PEN, 'lever     twelve rungs; red at idle and at full');
  Lab(2, 22, PEN, 'L L       ten lamps: dark until they are true');
  if upto < 3 then Exit;

  Lab(1, 24, GREEN, 'The right five - GEAR BRK FLAP WOW RWY - stay dark: they wait for');
  Lab(1, 25, GREEN, 'the wheels.');
  Lab(1, 27, REDPEN, 'The picture leaves the places; the code fills them.');
  Ring(1, 27, 26);
end;

{ ==========================================================================
   PAGE 6 - heading up, north up: the radar, the map, how far.
   ========================================================================== }
procedure PageScopes(upto: Integer);
begin
  Big(1, 1, INK, 'HEADING UP, NORTH UP');
  Lab(1, 3, INK, 'The radar is heading-up: every aeroplane turned into YOUR frame,');
  Lab(1, 4, INK, 'with the turn the ground already takes - the engine''s ROTXZ:');
  Lab(2, 6, PEN, 'x'' = x cos h - z sin h          right of the nose');
  Lab(2, 7, PEN, 'z'' = x sin h + z cos h          ahead');
  Lab(1, 8, PENCIL, '512 units a pixel (SAR 9): 22 pixels from the middle is 4.5 km.');
  Box(29, 22, 35, 27, PEN);
  Seg(32, 22.3, 32, 26.7, PENCIL, True);
  Seg(29.3, 24.5, 34.7, 24.5, PENCIL, True);
  Arrow(32, 24.9, 32, 24.1, PEN, True);
  Tag(33.2, 22.8, REDPEN, '+');
  Tag(30.2, 25.6, REDPEN, '+');
  Tag(29, 27.3, PENCIL, 'the radar');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'The map is north-up: the whole island, straight out of HMAP. A');
  Lab(1, 12, INK, 'pixel is a node, and the scale needs no divide:');
  Lab(2, 14, PEN, 'x * 64 / 55   =   x * 1192 >> 10');
  Lab(2, 15, PEN, 'height 0: sea      under 16: low land      16 and up: hills');
  if upto < 3 then Exit;

  Lab(1, 18, INK, 'NAV, how far to the airfield: Pythagoras, and the square root');
  Lab(1, 19, INK, 'a bit at a time, as in lesson 2D:');
  Lab(2, 21, PEN, 'd = hsqrt(dx * dx + dz * dz) / 250      tenths of a km');
  Lab(1, 22, PENCIL, 'A unit is 0.4 m: 2500 of them a kilometre.');
  Lab(1, 27, REDPEN, 'Your frame for the radar; the island''s for the map.');
  Ring(1, 27, 26);
end;
