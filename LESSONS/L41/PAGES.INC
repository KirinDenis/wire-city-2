{ ==========================================================================
   UNREAL MODE - small things the pages share, and pages 1-2.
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
   PAGE 1 - a viewer's trick. Max Muster's comment; FLAT2's way home and
   UNREAL1's; one line left out.
   ========================================================================== }
procedure PageTrick(upto: Integer);
begin
  Big(1, 1, INK, 'A VIEWER''S TRICK');
  Lab(1, 3, REDPEN, 'Lesson 29: unreal mode - real mode, DOS kept, and 4 GB.');
  Lab(1, 5, INK, 'Max Muster wrote under lesson 27 - his channel:');
  Lab(2, 6, PEN, 'youtube.com/@maxmuster7003');
  Lab(1, 8, INK, 'On a 386 there is an undocumented real mode: DS, ES, FS, GS up to');
  Lab(1, 9, INK, '4 GB, for instructions with the address size prefix, 67h.');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'FLAT2 went there and back. On the way home it did one more thing:');
  Lab(2, 13, GREEN, 'FLAT2    PE on  FS = 18h: 4 GB  the megabyte  FS = 10h: 64K  PE off');
  Lab(2, 14, PEN,   'UNREAL1  PE on  FS = 18h: 4 GB                               PE off');
  Lab(2, 15, PEN,   '         then the megabyte - in REAL mode, interrupts on');
  Lab(1, 17, PENCIL, 'FLAT2''s reason for that line: "the processor keeps the length a');
  Lab(1, 18, PENCIL, 'descriptor gave". That reason is the whole trick.');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'Real mode again, and FS = 0:');
  Lab(2, 22, PEN, 'mov  [fs:edi],edi       ; 67h: EDI whole, past 64K');
  Lab(2, 23, PENCIL, 'written 1048576 bytes, read back, nought wrong - DOS printing it');
  Lab(1, 28, REDPEN, 'Leave one line out, and the length stays.');
  Ring(1, 28, 21);
end;

{ ==========================================================================
   PAGE 2 - the hidden part. A segment register's sixteen bits and what is
   behind them; who fills it, and when.
   ========================================================================== }
procedure PageHidden(upto: Integer);
begin
  Big(1, 1, INK, 'THE HIDDEN PART');
  Lab(1, 3, INK, 'A segment register is wider than the sixteen bits you load:');
  Cellbox(2, 5, 6, PEN, 'FS');
  Cellbox(8, 5, 9, PENCIL, 'start, 32 bits');
  Cellbox(17, 5, 9, PENCIL, 'length, 32 bits');
  Cellbox(26, 5, 6, PENCIL, 'kind');
  Lab(2, 6, PEN, 'you see');
  Lab(8, 6, PENCIL, 'hidden: the processor''s own copy');
  Lab(1, 8, INK, 'Every address goes through the hidden part: the start is added,');
  Lab(1, 9, INK, 'the length is checked. The sixteen bits are only a name for it.');
  if upto < 2 then Exit;

  Lab(1, 11, INK, 'WHO FILLS IT, AND WHEN:');
  Lab(2, 13, PEN, 'protected mode   mov fs,ax   all of it, from line AX of the GDT');
  Lab(2, 14, REDPEN, 'real mode        mov fs,ax   the start, AX * 16 - and nothing else');
  Arrow(26, 15.5, 22, 15.5, REDPEN, True);
  Lab(27, 15, REDPEN, 'the length stays');
  Lab(1, 17, PENCIL, 'Real mode never writes a length: it never had to. The 8086 had');
  Lab(1, 18, PENCIL, 'no length to write - every segment was 64K, by the wires.');
  if upto < 3 then Exit;

  Lab(1, 20, INK, 'So FS = 18h in protected mode, PE off, then FS = 0 in real mode:');
  Cellbox(2, 22, 6, PEN, '0000h');
  Cellbox(8, 22, 9, REDPEN, 'start 0');
  Cellbox(17, 22, 9, REDPEN, 'length 4 GB');
  Cellbox(26, 22, 6, PENCIL, 'data');
  Lab(1, 24, GREEN, 'Intel never wrote it down. Every 386 and after does it.');
  Lab(1, 28, REDPEN, 'The hidden length outlives the mode that wrote it.');
  Ring(1, 28, 25);
end;
