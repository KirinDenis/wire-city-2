{ ==========================================================================
   UNREAL MODE - pages 3 and 4.
   ========================================================================== }

{ ==========================================================================
   PAGE 3 - big data, DOS kept. What unreal mode gives, what it does not,
   and the emulator that is kinder than the chip.
   ========================================================================== }
procedure PageKept(upto: Integer);
begin
  Big(1, 1, INK, 'BIG DATA, DOS KEPT');
  Lab(1, 3, INK, 'What FLAT3 had to build, unreal mode simply keeps:');
  Lab(2, 5, GREEN, 'DOS prints       the BIOS''s clock ticks       INT 16h reads keys');
  Lab(2, 6, PENCIL, 'no IDT, no interrupt controller moved, nothing to give back');
  Lab(1, 8, INK, 'Real mode, and any byte of 4 GB through ES, FS or GS.');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'What it does not give:');
  Lab(2, 12, PEN, 'big CODE      CS is still one 16-bit segment of 64K. Lesson 27''s');
  Lab(2, 13, PEN, '              FLY outgrew its code: that needed a 32-bit segment');
  Lab(2, 14, PEN, 'under EMM386  the processor is in virtual 8086 mode, not ours to');
  Lab(2, 15, PEN, '              switch - FLAT1''s PE bit says so');
  if upto < 3 then Exit;

  Lab(1, 17, INK, 'MEASURED: DOSBox-X does not check a length in real mode at all.');
  Lab(1, 18, INK, 'A control build with FLAT2''s 64K line put back read the megabyte');
  Lab(1, 19, INK, 'just the same. On a 386 that build stops:');
  Lab(2, 21, PEN, '[fs:edi] past 64K -> exception 13 -> real mode''s INT 0Dh is the');
  Lab(2, 22, PEN, 'BIOS''s IRQ 5 -> it returns to the same instruction, for ever');
  Lab(1, 24, PENCIL, 'In an emulator every real mode is unreal. A program must still');
  Lab(1, 25, PENCIL, 'make it so, for the machines that are not kind.');
  Lab(1, 28, REDPEN, 'Big data, not big code.');
  Ring(1, 28, 12);
end;

{ ==========================================================================
   PAGE 4 - a megabyte of pictures. Sixteen of them, the rings, one
   instruction each.
   ========================================================================== }
procedure PageBook(upto: Integer);
var i : Integer;
begin
  Big(1, 1, INK, 'A MEGABYTE OF PICTURES');
  Lab(1, 3, INK, 'Sixteen pictures of 320 x 200, drawn into HIMEM''s megabyte:');
  for i := 0 to 15 do
    Box(2 + i * 2, 5, 3.6 + i * 2, 6, PEN);
  Lab(2, 6, PENCIL, '16 x 64000 = 1024000 bytes - the megabyte has 1048576');
  Lab(1, 8, PENCIL, 'A .COM''s one segment could hold one of them.');
  if upto < 2 then Exit;

  Lab(1, 10, INK, 'The rings: the square of the distance from the middle.');
  Lab(2, 12, PEN, 'colour = 32 + (((x-160)^2 + (y-100)^2) / 512 + k*4) mod 64');
  Lab(2, 13, PENCIL, 'k*4: each picture moves the rings out four colours; sixteen');
  Lab(2, 14, PENCIL, 'pictures are 64 colours, and the last joins the first');
  Lab(1, 15, PENCIL, 'Over 64 the outer rings were finer than a pixel, and shimmered.');
  if upto < 3 then Exit;

  Lab(1, 17, INK, 'A picture a tick of the BIOS''s clock - one instruction:');
  Lab(2, 19, REDPEN, 'rep  movs dword [es:edi], dword [fs:esi]');
  Lab(2, 20, PENCIL, 'FS:ESI above 1 MB, ES:EDI = 0A0000h, the screen: ES = 0, 4 GB');
  Lab(2, 22, GREEN, 'and between two pictures: INT 16h - a key? SPACE stops, ESC ends');
  Lab(1, 28, REDPEN, 'Sixteen pictures, one instruction each.');
  Ring(1, 28, 20);
end;
