{ ==========================================================================
   REAL LAND - small things the pages share, and pages 1-3.
   ========================================================================== }

procedure LabXY(x, y: Integer; c: Integer; s: string);
begin
  SetTextStyle(DefaultFont, HorizDir, 1);
  SetTextJustify(LeftText, TopText);
  SetColor(c);
  OutTextXY(x, y, s);
end;

{ a box with a word in the middle of it: a byte, a field, a chip }
procedure Cellbox(u, v, w: Real; c: Integer; s: string);
begin
  Box(u, v, u + w, v + 1, c);
  SetTextStyle(DefaultFont, HorizDir, 1);
  SetTextJustify(CenterText, CenterText);
  SetColor(c);
  OutTextXY(CX(u + w / 2), CY(v + 0.5) + 1, s);
  SetTextJustify(LeftText, TopText);
end;

{ ==========================================================================
   PAGE 1 - the map is a file. The data, the average, the byte, DOS.
   ========================================================================== }
procedure PageFile(upto: Integer);
var i, j : Integer;
begin
  Big(1, 1, INK, 'THE MAP IS A FILE');
  Lab(1, 3, REDPEN, 'Lesson 2A: real land - Da Nang - lit by the sun, flown for real.');
  Lab(1, 5, INK, 'Every lesson flew over an island diamond-square made up. This one');
  Lab(1, 6, INK, 'flies over the coast of Vietnam: the bay, Son Tra, Hai Van.');
  Lab(2, 8, GREEN, 'open data: SRTM heights, a point every 73 m (Terrain Tiles)');
  Lab(2, 9, PEN, 'TOOLS\RealMap -> DANANG.MAP: 64 x 64 bytes, a node every 409.6 m');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'A node is not one point: it is the AVERAGE of the points in its');
  Lab(1, 12, INK, 'square, about thirty. One point could land on a roof or a ditch.');
  SetColor(PENCIL);
  for i := 0 to 5 do
    for j := 0 to 5 do
      PutPixel(CX(4 + i * 0.5), CY(14 + j * 0.5), PENCIL);
  Box(3.75, 13.75, 6.75, 16.75, PEN);
  Arrow(7.5, 15.25, 11, 15.25, REDPEN, True);
  Cellbox(11.5, 14.75, 4, REDPEN, 'byte');
  Lab(17, 14, PEN, '0      the sea: at or below 0.5 m');
  Lab(17, 15, PEN, '1..255 land: 1 + metres / 6.4');
  Lab(17, 16, PENCIL, 'here the top is 1088 m');
  if upto < 3 then Exit;

  Lab(1, 18, INK, 'Lesson 27''s host is still in real mode, and DOS is still there:');
  Lab(2, 20, PEN, 'mov ax,3D00h  int 21h       ; open DANANG.MAP');
  Lab(2, 21, PEN, 'mov ah,3Fh    int 21h       ; 4096 bytes into the game''s HMAP');
  Lab(2, 22, PEN, 'mov ah,3Eh    int 21h       ; close - then into protected mode');
  Lab(1, 24, PENCIL, 'SRTM data courtesy of the U.S. Geological Survey.');
  Lab(1, 28, REDPEN, 'A real place is 4096 bytes, and DOS reads it.');
  Ring(1, 28, 23);
end;

{ ==========================================================================
   PAGE 2 - one ruler. WORLDH, the colours in metres, the houses gone.
   ========================================================================== }
procedure PageRuler(upto: Integer);
begin
  Big(1, 1, INK, 'ONE RULER');
  Lab(1, 3, INK, 'The island''s WORLDH bent its bytes into hills:');
  Lab(2, 5, GREEN, 'h = (byte - 88) * 5, and twice as steep above 560');
  Lab(1, 7, INK, 'Real heights are already heights. WORLDH is a ruler now:');
  Lab(2, 9, PEN, 'h = byte * 16 units          16 units = 6.4 m');
  Lab(1, 10, PENCIL, 'This file says OWNWORLDH, and the engine leaves its own out.');
  if upto < 2 then Exit;

  Lab(1, 12, INK, 'The same unit everywhere: 0.4 m.');
  Lab(2, 14, PEN, 'a node      1024 units   409.6 m');
  Lab(2, 15, PEN, 'a map step    16 units     6.4 m');
  Lab(2, 16, PEN, 'the fighter   26 units    10.4 m of span');
  Lab(2, 17, GREEN, 'gravity: 9.8 m/s^2 at 0.4 m a unit and 18.2 ticks a second');
  if upto < 3 then Exit;

  Lab(1, 19, INK, 'The colours are metres too:');
  Cellbox(2, 21, 6, PEN, 'sea');
  Cellbox(8, 21, 7, PEN, 'beach');
  Cellbox(15, 21, 7, PEN, 'plain');
  Cellbox(22, 21, 7, PEN, 'forest');
  Cellbox(29, 21, 5, PEN, 'rock');
  Lab(7, 22, PENCIL, '0');
  Lab(14, 22, PENCIL, '6.4');
  Lab(21, 22, PENCIL, '154');
  Lab(28, 22, PENCIL, '704 m');
  Lab(1, 24, PENCIL, 'No houses for now: on a plain they grew on every square. Towns');
  Lab(1, 25, PENCIL, 'come back in a lesson of their own, where the map says they are.');
  Lab(1, 28, REDPEN, 'One unit for the ground and the air: 0.4 m.');
  Ring(1, 28, 22);
end;

{ ==========================================================================
   PAGE 3 - the light. The normal, the sun, the cosine: Lambert.
   ========================================================================== }
procedure PageLight(upto: Integer);
begin
  Big(1, 1, INK, 'THE LIGHT');
  Lab(1, 3, INK, 'How a slope faces: its four neighbours.');
  Lab(2, 5, PEN, 'gx = (east - west) * 16      over 2048 units');
  Lab(2, 6, PEN, 'gz = (north - south) * 16    over 2048 units');
  Lab(2, 7, PEN, 'the normal, the arrow out of the ground: (-gx, 2048, -gz)');
  if upto < 2 then Exit;

  { the ground, its arrow, the sun's arrow }
  SetColor(PENCIL);
  Line(CX(3), CY(15), CX(13), CY(12));
  Arrow(8, 13.5, 6.9, 9.8, PEN, True);
  Arrow(8, 13.5, 3.5, 11, REDPEN, True);
  Lab(6, 9, PEN, 'normal');
  Lab(1, 10, REDPEN, 'the sun');
  Lab(16, 10, INK, 'The sun stands north-west, half way');
  Lab(16, 11, INK, 'up the sky. How much light the');
  Lab(16, 12, INK, 'ground catches is how much the two');
  Lab(16, 13, INK, 'arrows agree:');
  Lab(16, 15, PEN, 'b = N . S / |N|');
  if upto < 3 then Exit;

  Lab(1, 18, INK, 'That number is the COSINE of the angle between them. Tilt the');
  Lab(1, 19, INK, 'ground away and the same sunlight is spread over more of it.');
  Lab(2, 21, PEN, 'light = 9 + (b - 724) * 24 / 1024, from 0 to 15');
  Lab(2, 22, PENCIL, 'flat ground 9; 15 degrees to the sun 13; 15 degrees away 4');
  Lab(1, 24, GREEN, 'The sun does not move: 4096 lights, worked out once, at the start.');
  Lab(1, 28, REDPEN, 'A slope catches light by the cosine of its angle to the sun.');
  Ring(1, 28, 31);
end;
