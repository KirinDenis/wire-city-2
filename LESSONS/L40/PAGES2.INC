{ ==========================================================================
   FRIEND AND FOE - pages 4, 5 and 6.
   ========================================================================== }

{ ==========================================================================
   PAGE 4 - a round that steers. What it keeps of lesson 22; the motor and
   the air; the fuse.
   ========================================================================== }
procedure PageRound(upto: Integer);
begin
  Big(1, 1, INK, 'A ROUND THAT STEERS');
  Lab(1, 3, INK, 'Four missiles on the rails, Backspace fires. Lesson 22''s laws:');
  Lab(2, 5, GREEN, 'a place in units and 256ths, a velocity in 256ths a tick,');
  Lab(2, 6, GREEN, 'gravity, and four quarter steps a tick, each one tested');
  Lab(2, 8, PEN, 'off the rail: your own velocity + 4 a tick along the nose');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'THE MOTOR, and then the air:');
  Lab(2, 12, PEN, '30 ticks:  speed += 3 a tick, up to 80     about 40 g');
  Lab(2, 13, PEN, 'after:     speed -= speed / 64             the air');
  Lab(2, 14, PENCIL, '80 units a tick: 0.4 m x 80 x 18.2 = 580 m/s, Mach 1.7');
  Lab(1, 15, PENCIL, 'After 120 ticks it destroys itself.');
  if upto < 3 then Exit;

  Lab(1, 17, INK, 'A FUSE, NOT A HIT. A round must touch. A missile goes off within');
  Lab(1, 18, INK, '16 units of a round''s box - beside anything flying, friend or foe.');
  Lab(2, 20, PEN, 'for a moment it becomes a round: HITPLANE, with one hit left');
  Lab(2, 21, PENCIL, 'lesson 21''s laws break the aeroplane from where the missile was');
  Lab(1, 23, GREEN, 'Measured: the fighter 1153 units off, hit in 19 ticks - a second.');
  Lab(1, 28, REDPEN, 'A missile is a round that steers.');
  Ring(1, 28, 17);
end;

{ ==========================================================================
   PAGE 5 - where it will be. The lead; the fin; the push and the speed.
   ========================================================================== }
procedure PageLead(upto: Integer);
begin
  Big(1, 1, INK, 'WHERE IT WILL BE');
  Lab(1, 3, INK, 'The head does not fly at the target. It flies at where it will be.');
  FBox(21.7, 6.7, 22.3, 7.3, PEN, PEN);
  Lab(20, 5, PEN, 'target');
  Arrow(22, 7, 29, 7, PENCIL, False);
  Diamond(30, 7, 0.4, REDPEN);
  Lab(28, 5, REDPEN, 'in "go" ticks');
  FBox(5.7, 10.7, 6.3, 11.3, PEN, PEN);
  Lab(3, 12, PEN, 'missile');
  SetLineStyle(DottedLn, 0, NormWidth);
  SetColor(PENCIL);
  Line(CX(6), CY(11), CX(22), CY(7));
  SetLineStyle(SolidLn, 0, NormWidth);
  Arrow(6, 11, 29.6, 7.1, REDPEN, True);
  Lab(2, 13, PEN, 'go   = distance / 80          ticks to get there, at top speed');
  Lab(2, 14, PEN, 'lead = its velocity * go      where it will have flown by then');
  Lab(1, 15, GREEN, 'Lesson 22''s traffic fired where you were, and missed a moving you.');
  if upto < 2 then Exit;

  Lab(1, 17, INK, 'THE FIN. The velocity it wants, minus the one it has, is a vector:');
  Lab(2, 19, PEN, 'd = want - v;   if |d| > 3:  d = d * 3 / |d|;   v += d');
  Lab(2, 20, PEN, 'then v is set back to the speed: the push turns, the motor drives');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'The same push, at two speeds:   turn rate = push / speed');
  Lab(2, 24, PEN, 'at 80 a tick:  3/80 of a radian a tick  =  39 degrees a second');
  Lab(2, 25, PEN, 'at 20 a tick:  3/20 of a radian a tick  = 156 degrees a second');
  Lab(1, 26, PENCIL, 'Fast, it cannot chase round a corner: it must turn early.');
  Lab(1, 28, REDPEN, 'A turn is a push across the path.');
  Ring(1, 28, 17);
end;

{ ==========================================================================
   PAGE 6 - the sine table read backwards. ATANPREP; ATAN2's fold; F5.
   ========================================================================== }
procedure PageAtan(upto: Integer);
begin
  Big(1, 1, INK, 'THE SINE TABLE BACKWARDS');
  Lab(1, 3, INK, 'The table has a sine for every step. An arctangent asks the other');
  Lab(1, 4, INK, 'way: which step has this slope? Slopes 0 to 1 are steps 0 to 32.');
  Lab(2, 6, PEN, 'for t = 0..64:  ATANT[t] = the step whose tangent is nearest t/64');
  Lab(2, 7, PENCIL, 'the tangent at the half step: (sin a + sin a+1) / (cos a + cos a+1)');
  Lab(1, 8, PENCIL, 'Once, at the start. 65 bytes.');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'ATAN2: fold the vector into the first eighth, read, unfold.');
  Lab(2, 12, PEN, '|x| <= |z|:  a = ATANT[|x| * 64 / |z|]');
  Lab(2, 13, PEN, 'else:        a = 64 - ATANT[|z| * 64 / |x|]');
  Lab(2, 14, PEN, 'south:       a = 128 - a');
  Lab(2, 15, PEN, 'west:        a = 256 - a');
  SetColor(PENCIL);
  Circle(CX(30), CY(15), CX(2));
  Line(CX(30), CY(12.5), CX(30), CY(17.5));
  Line(CX(27.5), CY(15), CX(32.5), CY(15));
  Line(CX(28.6), CY(13.6), CX(31.4), CY(16.4));
  Line(CX(31.4), CY(13.6), CX(28.6), CY(16.4));
  Lab(29, 11, PEN, '0');
  Lab(33, 14, PEN, '64');
  Lab(29, 18, PEN, '128');
  Lab(25, 14, PEN, '192');
  Lab(1, 17, PENCIL, 'One divide, and the circle''s symmetry does the rest.');
  if upto < 3 then Exit;

  Lab(1, 19, INK, 'F5 puts the eye where the missile is, and turns it:');
  Lab(2, 21, PEN, 'heading = atan2(vx, vz)');
  Lab(2, 22, PEN, 'pitch   = atan2(vy, sqrt(vx*vx + vz*vz))');
  Lab(1, 24, PENCIL, 'When it ends, the eye steps back 150 units along its path: the');
  Lab(1, 25, PENCIL, 'blast and the pieces are in front of it, not round it.');
  Lab(1, 28, REDPEN, 'An arctangent is the sine table read backwards.');
  Ring(1, 28, 24);
end;
