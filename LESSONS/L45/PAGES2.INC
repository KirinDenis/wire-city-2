{ ==========================================================================
   THE AEROPLANES - pages 5-8: the sun, the depth, the turns, the bank.
   ========================================================================== }

{ ==========================================================================
   PAGE 5 - the sun: a dot product, four lights, the sun turned instead.
   ========================================================================== }
procedure PageSun(upto: Integer);
begin
  Big(1, 1, INK, 'THE SUN');
  Lab(1, 3, INK, 'The sun stands in the south-east, high: s = (115, 205, -102),');
  Lab(1, 4, INK, '256 long. How square a face is to it is one sum, the DOT product:');
  Lab(2, 6, PEN, 'n . s  =  nx sx + ny sy + nz sz');
  Lab(1, 8, INK, '127 * 256 = 32512 when the face looks straight at the sun;');
  Lab(1, 9, INK, 'nought when the sun only grazes it; below nought, it is in shade.');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'Four lights a paint - four DAC registers for each:');
  FBox(2, 13, 6, 16, LIT0, INK);
  FBox(8, 13, 12, 16, LIT1, INK);
  FBox(14, 13, 18, 16, LIT2, INK);
  FBox(20, 13, 24, 16, LIT3, INK);
  Lab(2, 17, PEN, '40 %');
  Lab(8, 17, PEN, '60 %');
  Lab(14, 17, PEN, '80 %');
  Lab(20, 17, PEN, '100 %');
  Lab(2, 18, PENCIL, 'up to 0');
  Lab(8, 18, PENCIL, '< 11380');
  Lab(14, 18, PENCIL, '< 22760');
  Lab(20, 18, PENCIL, 'more');
  Lab(26, 13, PENCIL, 'the fighter''s');
  Lab(26, 14, PENCIL, 'Top paint:');
  Lab(26, 15, PEN, 'Kd .44 .50 .57');
  Lab(26, 16, PEN, '* 63: 28 32 36');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'The sun stands still; the aeroplane turns. So the sun is turned');
  Lab(1, 21, INK, 'into the aeroplane''s own frame, once - nine multiplies - and then');
  Lab(1, 22, INK, 'each triangle is three. Its stored normal is never turned at all.');
  Lab(2, 24, PENCIL, 'the fighter: 9 + 298 * 3 = 903 multiplies, not 298 * 12');
  Lab(1, 27, REDPEN, 'Turn the sun, not three hundred normals.');
  Ring(1, 27, 20);
end;

{ ==========================================================================
   PAGE 6 - why not the painter; the depth of every pixel; never cleared.
   ========================================================================== }
procedure PageDepth(upto: Integer);
begin
  Big(1, 1, INK, 'THE DEPTH OF EVERY PIXEL');
  Lab(1, 3, INK, 'Lesson 1E drew whole faces, the far ones first: the painter''s');
  Lab(1, 4, INK, 'order. A wing goes THROUGH the body - part of it in front, part');
  Lab(1, 5, INK, 'behind. No order of whole faces draws that right.');
  { the aeroplane from in front: the body, and the wing through it }
  SetColor(PEN);
  Circle(CX(9), CY(10.5), CX(2.2));
  Seg(2, 11.6, 6.9, 11.0, PEN, False);
  Seg(2, 12.2, 6.85, 11.6, PEN, False);
  Seg(11.15, 10.5, 16, 9.9, PEN, False);
  Seg(11.1, 11.1, 16, 10.5, PEN, False);
  Seg(6.9, 11.0, 11.15, 10.5, PENCIL, True);
  Seg(6.85, 11.6, 11.1, 11.1, PENCIL, True);
  Seg(2, 11.6, 2, 12.2, PEN, False);
  Seg(16, 9.9, 16, 10.5, PEN, False);
  Lab(18, 8, PENCIL, 'Which goes first, the wing');
  Lab(18, 9, PENCIL, 'or the body? A bit of each:');
  Lab(18, 10, PENCIL, 'the body hides the wing''s');
  Lab(18, 11, PENCIL, 'root, the wing hides the');
  Lab(18, 12, PENCIL, 'body''s belly.');
  if upto < 2 then Exit;

  Lab(1, 15, INK, 'So every PIXEL keeps how near it is: the DEPTH BUFFER, a double');
  Lab(1, 16, INK, 'word a pixel, 640 x 480 of them - 1200 KB, above 1 MB again. A');
  Lab(1, 17, INK, 'pixel is drawn only where it is nearer than what is there.');
  Lab(2, 19, PEN, 'D = 2^22 * 160 / z');
  Lab(13, 19, PENCIL, 'bigger is nearer, and it moves evenly');
  Lab(13, 20, PENCIL, 'across a row: one add a pixel');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'It is never cleared. The frame''s number sits in the top byte,');
  Lab(1, 23, INK, 'the depth in the 24 bits under it: last frame''s pixel is always');
  Lab(1, 24, INK, '"further". One compare does both jobs; every 255 frames, a clear.');
  Lab(1, 27, REDPEN, 'One compare: nearer, and this frame''s.');
  Ring(1, 27, 19);
end;

{ ==========================================================================
   PAGE 7 - three turns, one table: M = Y P R, nine multiplies a corner.
   ========================================================================== }
procedure Mat3(u, v: Integer; a, b, c: string);
begin
  Lab(u, v, PEN, a);
  Lab(u, v + 1, PEN, b);
  Lab(u, v + 2, PEN, c);
  Seg(u - 0.3, v + 0.1, u - 0.3, v + 2.9, PEN, False);
  Seg(u + 5.9, v + 0.1, u + 5.9, v + 2.9, PEN, False);
end;

procedure PageTurns(upto: Integer);
begin
  Big(1, 1, INK, 'THREE TURNS IN ONE TABLE');
  Lab(1, 3, INK, 'An aeroplane is turned three ways: the roll, the pitch and the');
  Lab(1, 4, INK, 'heading. Each is a table of nine, 256 = one:');
  Lab(2, 6, PENCIL, 'the roll R');
  Lab(13, 6, PENCIL, 'the pitch P');
  Lab(24, 6, PENCIL, 'the heading Y');
  Mat3(2, 7, ' cr  sr   0', '-sr  cr   0', '  0   0   1');
  Mat3(13, 7, '  1   0   0', '  0  cp  sp', '  0 -sp  cp');
  Mat3(24, 7, ' cy   0  sy', '  0   1   0', '-sy   0  cy');
  Lab(2, 11, PENCIL, 'right wing down');
  Lab(13, 11, PENCIL, 'nose up');
  Lab(24, 11, PENCIL, 'nose east at 64');
  if upto < 2 then Exit;

  Lab(1, 13, INK, 'Multiplied together ONCE for the aeroplane - M = Y P R: rolled');
  Lab(1, 14, INK, 'first, then pitched, then turned - and every corner goes through');
  Lab(1, 15, INK, 'one table. Nine multiplies a corner, not twenty seven.');
  Lab(2, 17, PEN, 'x'' = M[0] x + M[1] y + M[2] z,  and two rows more');
  if upto < 3 then Exit;

  Lab(1, 19, INK, 'Then moved to where it is, and to the eye exactly as the ground');
  Lab(1, 20, INK, 'is: the heading, the pitch, the lens and the roll.');
  Lab(1, 22, GREEN, 'Your own aeroplane, seen from outside with F3, takes the pitch');
  Lab(1, 23, GREEN, 'and the roll you fly. The traffic, its heading, its climb - and the');
  Lab(1, 24, GREEN, 'bank of the next page.');
  Lab(1, 27, REDPEN, 'Three turns, multiplied once.');
  Ring(1, 27, 15);
end;

{ ==========================================================================
   PAGE 8 - a turn is a bank: the lift leans; the bank read off the turn.
   ========================================================================== }
procedure PageBank(upto: Integer);
begin
  Big(1, 1, INK, 'A TURN IS A BANK');
  Lab(1, 3, INK, 'The traffic makes up its flight: straight on, then a turn - a step');
  Lab(1, 4, INK, 'every 2nd, 4th or 8th tick - then a climb. It does not turn by');
  Lab(1, 5, INK, 'swinging its nose: it BANKS, and the leaning lift pulls it round.');
  { from behind, banked 60 degrees to the right: the wing from upper left
    to lower right, the lift square to it }
  SetLineStyle(SolidLn, 0, ThickWidth);
  SetColor(PEN);
  Line(CX(7.5), CY(9.9), CX(10.5), CY(15.1));
  SetLineStyle(SolidLn, 0, NormWidth);
  SetFillStyle(SolidFill, PEN);
  FillEllipse(CX(9), CY(12.5), 6, 6);
  Arrow(9, 12.5, 12.64, 10.4, PEN, True);
  Tag(12.9, 9.9, PEN, 'lift');
  Seg(9, 10.4, 12.64, 10.4, PENCIL, True);
  Seg(12.64, 10.4, 12.64, 12.5, PENCIL, True);
  Arrow(9, 12.5, 9, 10.4, PENCIL, False);
  Tag(6.3, 8.9, PENCIL, 'holds it up');
  Arrow(9, 12.5, 12.6, 12.5, PENCIL, False);
  Tag(12.9, 12.2, PENCIL, 'turns it');
  Arrow(9, 12.5, 9, 16.0, PENCIL, False);
  Tag(9.4, 15.8, PENCIL, 'weight');
  Lab(19, 8, GREEN, 'tan(bank) = v w / g');
  Lab(19, 10, PEN, 'the bomber: 220 m/s,');
  Lab(19, 11, PEN, 'w = 2 pi / 56 s = 0.112');
  Lab(19, 12, PEN, '220 * 0.112 / 9.8 = 2.5');
  Lab(19, 13, PEN, 'so 68 degrees');
  if upto < 2 then Exit;

  Lab(1, 17, INK, 'The game reads the bank off the turn: the heading''s steps in the');
  Lab(1, 18, INK, 'last eight ticks. A standard turn always has two, a number that');
  Lab(1, 19, INK, 'stands still - and the wings go an eighth of the way to it a tick:');
  Lab(2, 20, PEN, 'bank += (steps * 344 - bank) / 8              (sixteenths)');
  Lab(1, 21, PENCIL, 'Tick by tick the turn is a kick and three nothings: wings that');
  Lab(1, 22, PENCIL, 'follow kicks rock. One step is 30 degrees, two 60, four 75.');
  if upto < 3 then Exit;

  Lab(1, 24, INK, 'The fighter chasing you turns twice as hard: 75 degrees at most.');
  Lab(1, 25, INK, 'Wavering on your tail - left, right, left - its wings stay level.');
  Lab(1, 27, REDPEN, 'The bank is read off the turn.');
  Ring(1, 27, 15);
end;
