{ ==========================================================================
   REAL LAND - pages 4, 5 and 6.
   ========================================================================== }

{ ==========================================================================
   PAGE 4 - triangles and Gouraud.
   ========================================================================== }
procedure PageGour(upto: Integer);
begin
  Big(1, 1, INK, 'TRIANGLES AND GOURAUD');
  Lab(1, 3, INK, 'Four corners of real ground are not in one plane. Three are.');
  Box(3, 5, 9, 9, PEN);
  SetColor(REDPEN);
  Line(CX(3), CY(9), CX(9), CY(5));
  Lab(10, 6, INK, 'each square, cut along its diagonal:');
  Lab(10, 7, INK, 'two triangles - and no lines round it');
  Lab(10, 8, PENCIL, 'the light shows the shape now');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'The light is known at the three corners only. In between it is a');
  Lab(1, 12, INK, 'straight line, twice:');
  Lab(2, 14, PEN, 'down the edges, row by row        x and light, 16.16');
  Lab(2, 15, PEN, 'along each row, pixel by pixel    light += its step');
  Lab(2, 16, PENCIL, 'one divide an edge, one divide a row, then only adds');
  Lab(1, 17, GREEN, 'Henri Gouraud''s shading. A corner shared by six triangles has one');
  Lab(1, 18, GREEN, 'light, so no edge shows anywhere.');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'The colour is the band and the light: sixteen lights a band.');
  Cellbox(2, 22, 6, PEN, 'sea');
  Cellbox(8, 22, 6, PEN, 'beach');
  Cellbox(14, 22, 6, PEN, 'plain');
  Cellbox(20, 22, 6, PEN, 'forest');
  Cellbox(26, 22, 6, PEN, 'rock');
  Lab(2, 23, PENCIL, '128');
  Lab(26, 23, PENCIL, '..207');
  Lab(2, 25, PEN, 'colour = 128 + (band - 1) * 16 + light');
  Lab(1, 28, REDPEN, 'The light is drawn between the corners.');
  Ring(1, 28, 20);
end;

{ ==========================================================================
   PAGE 5 - real numbers. What was checked, what was wrong, what it is now.
   ========================================================================== }
procedure PageNumbers(upto: Integer);
begin
  Big(1, 1, INK, 'REAL NUMBERS');
  Lab(1, 3, INK, 'The ground is real, so everything was measured against it:');
  Lab(2, 5, GREEN, 'right    the ground, gravity, the fighter''s 10.4 m');
  Lab(2, 6, REDPEN, 'wrong    the speed: 300 km/h, a third of a jet''s');
  Lab(2, 7, REDPEN, '         the turn: three times too sharp for that speed');
  Lab(2, 8, REDPEN, '         the big aeroplanes: 14 to 18 m, real ones 28 to 40');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'The turn is physics, and physics has one formula:');
  Lab(2, 12, PEN, 'turn rate = g * (n - cos(pitch)) / v');
  Lab(2, 13, PENCIL, 'in eighths of a step a tick: 1542 * (n - cos) / vel');
  Lab(2, 14, PENCIL, 'the code had 2560 * (n - cos), times 2. Times 0.6 is right: 3/5');
  Lab(1, 16, INK, 'A climb pays exactly g: 4.73 vel a tick. The air: 0.6 at 5 km.');
  if upto < 3 then Exit;

  Lab(2, 18, PEN, 'cruise   900 km/h        dry top 950, the burner half again');
  Lab(2, 19, PEN, 'stall    254 km/h        the flight computer: 9 G at most');
  Lab(2, 20, PEN, 'ceiling  11 km           the tapes in km/h and metres');
  Lab(2, 21, PEN, 'traffic  160 to 250 m/s  transport and tanker 40 m across');
  Lab(1, 23, PENCIL, 'Measured: level, 905 km/h rising to 933; a full pull, 7.8 G.');
  Lab(1, 28, REDPEN, 'The turn is g times (n - cos) over v.');
  Ring(1, 28, 19);
end;

{ ==========================================================================
   PAGE 6 - the gun, the missile, and a number past a word.
   ========================================================================== }
procedure PageWord(upto: Integer);
begin
  Big(1, 1, INK, 'PAST A WORD');
  Lab(1, 3, INK, 'A 30 mm gun: 1000 m/s, 137 units a tick, and yours 34 more.');
  Lab(2, 5, PEN, '171 units a tick, in 256ths: 43776');
  Lab(2, 6, REDPEN, 'a signed word stops at 32767');
  if upto < 2 then Exit;

  Lab(1, 8, INK, 'So the unit changed, not the register: 128ths of a unit a tick.');
  Lab(2, 10, PEN, 'imul cx          ; DX:AX = cos * 256 * 137');
  Lab(2, 11, PEN, 'shrd ax,dx,1     ; AX = all 32 bits, halved: 128ths');
  Lab(2, 12, PENCIL, 'gravity is 9.5 of them a tick: 9 and 10 by turns');
  Lab(1, 14, INK, 'And a round now takes EIGHT steps a tick, not four: 171 in four');
  Lab(1, 15, INK, 'is 43 a step, and a fighter is 28 across - it would step over it.');
  if upto < 3 then Exit;

  Lab(2, 17, PEN, 'the gun       36 rounds a second, 150 in the belt');
  Lab(2, 18, PEN, 'the hulls     a fighter 2 shells, the big ones 6 and 8, you 3');
  Lab(2, 19, PEN, 'the missile   Mach 2.5, 25 g along, 40 g across, 8 steps');
  Lab(1, 21, PENCIL, 'Measured: the bomber from 495 m, hit in 0.9 s. The fighter from');
  Lab(1, 22, PENCIL, '185 m, crossing: missed - closer than the turn it would need.');
  Lab(1, 28, REDPEN, 'A number outgrew its word: change its unit.');
  Ring(1, 28, 22);
end;
