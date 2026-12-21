{ ==========================================================================
   FRIEND AND FOE - small things the pages share, and pages 1-3.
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

{ a diamond round a point, in cells: the foe's mark }
procedure Diamond(u, v, h: Real; c: Integer);
begin
  SetColor(c);
  Line(CX(u), CY(v - h), CX(u + h), CY(v));
  Line(CX(u + h), CY(v), CX(u), CY(v + h));
  Line(CX(u), CY(v + h), CX(u - h), CY(v));
  Line(CX(u - h), CY(v), CX(u), CY(v - h));
end;

{ ==========================================================================
   PAGE 1 - friend and foe. The five, their sides, their marks; a friend's
   gun; what you lock is your business.
   ========================================================================== }
procedure PageSides(upto: Integer);
begin
  Big(1, 1, INK, 'FRIEND AND FOE');
  Lab(1, 3, REDPEN, 'Lesson 28: the five aeroplanes take sides, and you get missiles.');
  Lab(1, 5, INK, 'Lesson 20 boxed every aeroplane in green. Now each slot has a side:');
  Diamond(3, 7.5, 0.6, PENCIL);
  Lab(5, 7, INK, 'fighter, bomber, radar picket');
  Lab(22, 7, PENCIL, 'FOES: they shoot');
  Box(2.4, 8.9, 3.6, 10.1, GREEN);
  Lab(5, 9, INK, 'transport, tanker');
  Lab(22, 9, GREEN, 'OURS: they never do');
  Lab(1, 11, PENCIL, 'FRIEND db 0,0,0,1,1 - one byte a slot, and the marks read it.');
  if upto < 2 then Exit;

  Lab(1, 13, INK, 'A friend''s gun is three lines at the top of AIM:');
  Lab(2, 15, PEN, 'cmp  byte [FRIEND+bx],0    ; one of ours?');
  Lab(2, 16, PEN, 'je   .foe                  ;   no: a foe aims');
  Lab(2, 17, PEN, 'ret                        ; a friend never turns on you');
  Lab(1, 19, PENCIL, 'The fighter still chases you: it is a foe. The big ones circle.');
  if upto < 3 then Exit;

  Lab(1, 21, INK, 'And nothing stops YOUR gun. A round does not ask whose aeroplane');
  Lab(1, 22, INK, 'it hits: lesson 22''s laws break a friend like a foe.');
  Box(3, 24, 5, 26, REDPEN);
  Lab(6, 24, REDPEN, 'the lock: red, friend or foe - the colour that');
  Lab(6, 25, REDPEN, 'means "this one"');
  Lab(1, 28, REDPEN, 'What you lock, and what you shoot, is yours.');
  Ring(1, 28, 22);
end;

{ ==========================================================================
   PAGE 2 - a lock is one byte. Enter steps it on; the latch; the range is a
   root in double words.
   ========================================================================== }
procedure PageLock(upto: Integer);
var i : Integer;
begin
  Big(1, 1, INK, 'A LOCK IS ONE BYTE');
  Lab(1, 3, INK, 'lockt: which of the five you mean, 0 to 4 - or FFh, nothing.');
  for i := 0 to 4 do
    Cellbox(3 + i * 5, 5, 4, PEN, Chr(Ord('0') + i));
  Arrow(8.5, 4.5, 12.5, 4.5, REDPEN, True);
  Lab(4, 6, PENCIL, 'Enter: the next one flying and in sight, round the five');
  Lab(1, 8, PENCIL, 'It lets go by itself: shot down, out past 8500, or put back.');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'A press, not a hold. A frame is a sixteenth of a second, and a');
  Lab(1, 11, INK, 'quick tap goes down and up between two of them: KEYS[] saw nothing.');
  Lab(2, 13, PEN, 'KBINT, down:  KHIT[key] = 1   - only a key that was up');
  Lab(2, 14, PEN, 'the reader:   if KHIT[key]: KHIT[key] = 0, and act');
  Lab(1, 15, PENCIL, 'FLAT3 kept one latch, for Esc. Now every key has one.');
  if upto < 3 then Exit;

  Lab(1, 17, INK, 'The range is a square root of a sum of squares:');
  Lab(2, 19, PEN, 'range = sqrt(dx*dx + dy*dy + dz*dz)');
  Lab(2, 20, PENCIL, '8500 squared is 72 million: three of them do not fit 16 bits');
  Lab(2, 22, PEN, 'imul eax,eax      ; a square, in a double word');
  Lab(2, 23, PEN, 'div  ebx          ; x / g: Newton''s step, lesson 21''s root');
  Lab(1, 25, GREEN, 'Lesson 21''s root divided DX:AX by a word - past 2^30, it faulted.');
  Lab(1, 28, REDPEN, 'The 386 takes the root in one register.');
  Ring(1, 28, 20);
end;

{ ==========================================================================
   PAGE 3 - the eye, three keys. A camera is six numbers; F3, F4, F5.
   ========================================================================== }
procedure PageEye(upto: Integer);
begin
  Big(1, 1, INK, 'THE EYE, THREE KEYS');
  Lab(1, 3, INK, 'A camera is six numbers: where it is, and which way it looks.');
  Lab(1, 4, GREEN, 'Lesson 20 wrote other numbers into them for one frame, and drew.');
  if upto < 2 then Exit;

  Cellbox(2, 6, 4, PEN, 'F3');
  Lab(7, 6, INK, 'each of the five, then you, then the cockpit');
  Cellbox(2, 8, 4, REDPEN, 'F4');
  Lab(7, 8, INK, 'the LOCK - and the eye goes where Enter puts it');
  Cellbox(2, 10, 4, PEN, 'F5');
  Lab(7, 10, INK, 'the missile: its place, along its velocity');
  Lab(1, 12, PENCIL, 'F3 starts behind the aeroplane, along ITS heading. F4 starts along');
  Lab(1, 13, PENCIL, 'YOURS: the target the way you are flying at it, nearer.');
  if upto < 3 then Exit;

  Lab(1, 15, INK, 'F5 has three of the six for free - where the missile is. The other');
  Lab(1, 16, INK, 'three are which way its velocity points:');
  Arrow(6, 23, 14, 18, REDPEN, True);
  SetColor(PENCIL);
  Line(CX(6), CY(23), CX(14), CY(23));
  Line(CX(14), CY(23), CX(14), CY(18));
  Lab(8, 23, PENCIL, 'east: vx');
  Lab(15, 20, PENCIL, 'north: vz');
  Lab(19, 18, PEN, 'heading = the angle of (vx, vz)');
  Lab(19, 19, PEN, 'pitch = the angle of (vy, flat)');
  Lab(19, 21, PENCIL, 'an ARCTANGENT. There is');
  Lab(19, 22, PENCIL, 'none in the machine.');
  Lab(1, 28, REDPEN, 'A camera is six numbers: three are the angles of a vector.');
  Ring(1, 28, 29);
end;
