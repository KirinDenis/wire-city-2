{ ==========================================================================
   SVGA - small things the pages share, and pages 1-3.
   ========================================================================== }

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
   PAGE 1 - ask the card. Mode 13h is the VGA's; VBE answers for the rest.
   ========================================================================== }
procedure PageAsk(upto: Integer);
begin
  Big(1, 1, INK, 'ASK THE CARD');
  Lab(1, 3, REDPEN, 'Lesson 2B: VESA, the linear frame buffer, Da Nang in 640 x 480.');
  Lab(1, 5, INK, 'Mode 13h is the VGA''s: 320 x 200, 256 colours, at A000h, on');
  Lab(1, 6, INK, 'every PC. Every mode above it belongs to a CARD - and every card');
  Lab(1, 7, INK, 'numbers its modes its own way. So a program does not guess. It asks.');
  Lab(2, 9, GREEN, 'mode 13h       320 x 200    A000h     the VGA''s, every machine');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'The VESA BIOS Extension answers through INT 10h, AH = 4Fh:');
  Lab(2, 13, PEN, '4F00h  the card: its name, VBE version, memory, and a LIST');
  Lab(2, 14, PEN, '       of its mode numbers, FFFFh at the end');
  Lab(2, 15, PEN, '4F01h  one mode: width +12h  height +14h  bits +19h');
  Lab(2, 16, PEN, '       pitch +10h  frame buffer +28h  attributes +00h');
  Lab(2, 17, PEN, '4F02h  set it - with 4000h added: "the linear frame buffer"');
  Lab(1, 18, PENCIL, 'attributes: bit 0 supported, bit 4 graphics, bit 7 a frame buffer');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'What the course page''s DOS PC answered, VESAINFO:');
  Lab(2, 22, PEN, 'S3 Incorporated. Trio64     VBE 2.0     2048 KB');
  Lab(2, 23, PEN, '4101h   640 x 480 x 8   pitch 640   at C0000000h');
  Lab(2, 24, PENCIL, '4100h   640 x 400 x 8;   4-bit modes banked only, at A000h');
  Lab(1, 28, REDPEN, 'Ask for a mode by its size, never by its number.');
  Ring(1, 28, 24);
end;

{ ==========================================================================
   PAGE 2 - the fourth gigabyte. The bus, the card, Max Muster's segments.
   ========================================================================== }
procedure PageGig(upto: Integer);
begin
  Big(1, 1, INK, 'THE FOURTH GIGABYTE');
  Lab(1, 3, INK, 'C0000000h is not in the memory sticks. The BUS hands every');
  Lab(1, 4, INK, 'read and write there to the card: its memory, at an address');
  Lab(1, 5, INK, 'the card chose.');
  { the address space: 0 at the bottom, 4 GB at the top }
  Box(3, 7, 7, 17, PENCIL);
  FBox(3, 15, 7, 17, PAPER, GREEN);
  Lab(3, 15, GREEN, ' RAM');
  FBox(3, 9, 7, 10, PAPER, REDPEN);
  Lab(3, 9, REDPEN, ' card');
  Lab(8, 7, PENCIL, 'FFFFFFFFh  4 GB');
  Lab(8, 9, REDPEN, 'C0000000h  the picture, 307200 bytes');
  Lab(8, 15, GREEN, '00100000h  HIMEM''s: the back buffer');
  Lab(8, 16, GREEN, '00000000h  DOS, our program');
  if upto < 2 then Exit;

  Lab(1, 18, INK, 'Real mode cannot reach it; lesson 29''s unreal mode can. MAX');
  Lab(1, 19, INK, 'MUSTER''s way, from his comment: DS and ES come back 4 GB long,');
  Lab(1, 20, INK, 'and are loaded with OUR segment again:');
  Lab(2, 22, PEN, 'EDI = C0000000h - CS * 16     ES:EDI is the card');
  Lab(2, 23, PEN, 'ESI = the picture - CS * 16   DS:ESI is the picture');
  Lab(2, 24, PENCIL, 'the start plus the offset wraps round at 4 GB: any address');
  if upto < 3 then Exit;

  Lab(2, 26, PEN, 'rep movsd   =  F3 67 66 A5     no segment prefix at all');
  Lab(1, 28, REDPEN, 'The picture is in the card, where the card puts it.');
  Ring(1, 28, 26);
end;

{ ==========================================================================
   PAGE 3 - the pitch. A line of the card's memory, and a line of screen.
   ========================================================================== }
procedure PagePitch(upto: Integer);
var i : Integer;
begin
  Big(1, 1, INK, 'THE PITCH');
  Lab(1, 3, INK, 'BytesPerScanLine: how far apart two lines are in the card''s');
  Lab(1, 4, INK, 'memory. It may be MORE than the width. Max Muster''s example:');
  Lab(2, 6, PEN, '640 x 480 x 8,  1024 bytes a line');
  for i := 0 to 4 do
  begin
    FBox(3, 8 + i, 18, 9 + i, PAPER, PEN);
    FBox(18, 8 + i, 27, 9 + i, PAPER, PENCIL);
  end;
  Lab(7, 13, PEN, '640 seen');
  Lab(19, 13, PENCIL, '384 nobody sees');
  if upto < 2 then Exit;

  Lab(1, 15, INK, 'So the copy goes a line at a time:');
  Lab(2, 17, PEN, 'for (y = 0; y < 480; y++)');
  Lab(2, 18, PEN, '    memcpy(lfb + y * PITCH, picture + y * 640, 640);');
  Lab(1, 19, PENCIL, 'in one piece, a wider pitch shears the picture: every line');
  Lab(1, 20, PENCIL, 'lands further left than the one above it');
  if upto < 3 then Exit;

  Lab(1, 22, INK, 'And what it costs, measured by LFB on the course page:');
  Lab(2, 24, GREEN, 'a hundred screens in 5 ticks: 364 a second, under 3 ms each');
  Lab(1, 25, PENCIL, 'the copy is not the price of 640 x 480. The drawing is.');
  Lab(1, 28, REDPEN, 'Step by the pitch, never by the width.');
  Ring(1, 28, 19);
end;
