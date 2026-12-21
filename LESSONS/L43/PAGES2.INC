{ ==========================================================================
   SVGA - pages 4, 5 and 6.
   ========================================================================== }

{ ==========================================================================
   PAGE 4 - two layers. The world 640 x 480, the glass 320 x 200 doubled.
   ========================================================================== }
procedure PageLayer(upto: Integer);
begin
  Big(1, 1, INK, 'TWO LAYERS');
  Lab(1, 3, INK, 'Lesson 2A''s REAL wrote "y * 320" into forty routines. Only');
  Lab(1, 4, INK, 'four of them draw the WORLD, and those four learn 640:');
  Lab(2, 6, PEN, 'SCANPOLY  GTRI       the ground''s triangles, flat and Gouraud');
  Lab(2, 7, PEN, 'WLINE     HITBANDS   rounds, missiles, markers, a hit''s flare');
  Lab(1, 8, PENCIL, 'into a buffer of 307200 bytes above 1 MB, with 32-bit offsets');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'Everything else is the GLASS - the tapes, the ladder, the words,');
  Lab(1, 11, INK, 'the map - and stays as it was: 320 x 200, in the old buffer.');
  Lab(1, 12, INK, 'One variable switches the layer:');
  Lab(2, 14, PEN, 'bufseg = the world    sky, ground, traffic, rounds');
  Lab(2, 15, PEN, 'bufseg = the glass    nought everywhere, then the HUD');
  Lab(1, 16, GREEN, 'every routine that loads ES from [bufseg] draws where it says');
  if upto < 3 then Exit;

  { the glass, laid on the world }
  Box(3, 18, 23, 27, PEN);
  Box(5, 19, 21, 26, REDPEN);
  Lab(3, 27, PEN, 'world 640 x 480');
  Lab(5, 19, REDPEN, ' glass x 2');
  Lab(24, 19, INK, 'COMPOSE: a glass');
  Lab(24, 20, INK, 'pixel not nought');
  Lab(24, 21, INK, 'is 2 x 2 of the');
  Lab(24, 22, INK, 'world, 40 rows');
  Lab(24, 23, INK, 'down: (160, 100)');
  Lab(24, 24, INK, 'on (320, 240)');
  Lab(1, 28, REDPEN, 'One variable switches the layer.');
  Ring(1, 28, 16);
end;

{ ==========================================================================
   PAGE 5 - the lens. FOCAL doubles; square pixels; the cull widens.
   ========================================================================== }
procedure PageLens(upto: Integer);
begin
  Big(1, 1, INK, 'THE LENS');
  Lab(1, 3, INK, 'Twice the pixels across, so twice the focal length:');
  Lab(2, 5, PEN, 'FOCAL  = 440   the world:  atan(320 / 440) = 36 degrees a side');
  Lab(2, 6, PEN, 'HFOCAL = 220   the glass, drawn twice the size: the same');
  Lab(1, 7, GREEN, 'so the ladder''s horizon stands where the world''s horizon is');
  if upto < 2 then Exit;

  Lab(1, 9, INK, 'One FOCAL across and down is right only if a pixel is SQUARE.');
  Lab(2, 11, PEN, '640 x 480 on a 4:3 screen     640/480 = 4/3: square');
  Lab(2, 12, PENCIL, '320 x 200 on a 4:3 screen     each pixel 1.2 times taller');
  Lab(1, 13, PENCIL, 'REAL''s picture was stretched that much; this one is not.');
  Lab(1, 14, INK, 'The view: 72 degrees across, 57 down.');
  if upto < 3 then Exit;

  Lab(1, 16, INK, 'The ground is cut where the screen ends. The screen is taller now:');
  Lab(2, 18, PEN, 'up and down   240 / 440 = 0.55     the cut  1/2 -> 9/16');
  Lab(2, 19, PEN, 'banked        400 / 440 = 0.91     the cut  7/8 -> 15/16');
  Lab(1, 20, PENCIL, '400 is the corner: sqrt(320^2 + 240^2). 7/8 would cut it off.');
  Lab(1, 28, REDPEN, '640 x 480 has square pixels.');
  Ring(1, 28, 14);
end;

{ ==========================================================================
   PAGE 6 - past 64K, again. The top halves, and what it costs.
   ========================================================================== }
procedure PagePast(upto: Integer);
begin
  Big(1, 1, INK, 'PAST 64K, AGAIN');
  Lab(1, 3, INK, 'In the 32-bit segment, LODSB, STOSB, REP and LOOP count with');
  Lab(1, 4, INK, 'ESI, EDI and ECX - all 32 bits. REAL''s code sets SI and DI.');
  Lab(2, 6, PEN, 'mov  si, HUDF     ; only the low half');
  Lab(2, 7, PEN, 'lodsb             ; reads DS:ESI - the top half too');
  if upto < 2 then Exit;

  Lab(1, 9, INK, 'The first flight had a HUD with no words. BLIT ended with');
  Lab(1, 10, INK, 'ESI = 307200, its top half 4 - and every letter was read from');
  Lab(1, 11, INK, 'four times 64K further on.');
  Lab(2, 13, PEN, 'pushad ... popad     the new routines put every register back');
  Lab(2, 14, PEN, 'movzx esi, si        or leave the top halves nought');
  if upto < 3 then Exit;

  Lab(1, 16, INK, 'And the price of the picture: 4.8 times the pixels to fill.');
  Lab(2, 18, GREEN, 'FLY480 on the course page, 90000 cycles:');
  Lab(2, 19, GREEN, '23 frames a second over the sea, 18 banked over the hills');
  Lab(1, 20, PENCIL, 'This lesson''s DOS PC runs three times the course''s 30000.');
  Lab(1, 28, REDPEN, 'A top half left behind waits for the next LODSB.');
  Ring(1, 28, 24);
end;
