; ============================================================================
;  LFB.ASM - Lesson 2B, step 2. 640 x 480: VESAINFO's mode set, and a
;  picture copied into the card's memory line by line, by its pitch.
;
;      FASM LFB.ASM LFB.COM
;
;  VESAINFO asked the card for its modes. This step takes one - 640 x 480,
;  256 colours, with a LINEAR FRAME BUFFER - found by its size, never by its
;  number, and sets it with the bit that asks for the buffer: 4F02h, BX =
;  the number + 4000h. Then the whole 307200 bytes of the screen are one
;  block of memory, at the address 4F01h gave: in DOSBox's S3, C0000000h -
;  the fourth gigabyte.
;
;  REAL MODE CANNOT REACH IT. Lesson 29's unreal mode can: a segment's hidden
;  length outlives the mode that wrote it. This time the trip gives the
;  4 GB length to DS and ES - and back in real mode they are loaded with OUR
;  segment again, as any .COM has them. That is MAX MUSTER's way, from his
;  comment under lesson 29 (https://www.youtube.com/@maxmuster7003):
;
;      DS = ES = our segment, its start CS * 16, its length 4 GB
;      EDI = the buffer's address - CS * 16       so ES:EDI is the buffer
;      ESI = the picture's address - CS * 16      so DS:ESI is the picture
;      REP MOVSD                                   no segment prefix at all
;
;  The start plus the offset wraps round at 4 GB, so every address there is
;  can be reached from any start. Lesson 29 put FS at nought and paid a 64h
;  prefix on every [FS:...]; here every instruction keeps its default
;  segments, and the data of the program is where it always was.
;
;  THE PITCH. The picture is drawn above 1 MB, in HIMEM's memory, 640 bytes
;  a line. The card's lines are BytesPerScanLine apart - 640 here, but Max's
;  own example is a card with 1024 - so the picture goes over a line at a
;  time: 640 bytes, then the screen pointer moves on by the PITCH, not by
;  the width. Copied in one piece, a card with a wider pitch would show the
;  picture sheared, every line further to the left than the one above it.
;
;  And a line at a time can come from anywhere: the screen's first line is
;  taken from line K of the picture, and K moves two lines a frame - the
;  picture rolls up through the screen, a frame each time the beam goes
;  back to the top. Esc stops it, and then a hundred copies are timed by
;  the BIOS's clock: what one 640 x 480 screen costs.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER:
;
;      THE PICTURE IS IN THE CARD'S MEMORY, AND THE BUS PUTS THAT MEMORY AT
;      AN ADDRESS THE CARD CHOOSES. A store to C0000000h does not go to the
;      memory sticks at all: the bus hands it to the card. How wide a line
;      is there is the card's business too - the pitch is how the card laid
;      its memory out, not how wide the screen is.
;
;  Owlos - legacy software modernization - https://owlos.sk
; ============================================================================
format binary as 'com'
        org  100h

        jmp  Boot               ; over the data and the routines

; ---- the text ---------------------------------------------------------------
CrLf    db 13, 10, '$'
Head1   db '640 x 480 - THE LINEAR FRAME BUFFER', 13, 10, 13, 10, '$'
TNoVbe  db 'This card has no VESA BIOS: 4F00h was not answered.', 13, 10, '$'
TNoMode db 'The card offers no 640 x 480 x 8 with a linear frame buffer.', 13, 10, '$'
TMode   db '  the mode ........................... $'
TPitch  db '  the pitch, bytes a line ............ $'
TLfb    db '  the frame buffer, at ............... $'
TV86    db 'Virtual 8086: a memory manager owns the processor, not us.', 13, 10
        db 'Unreal mode needs real mode - nothing was changed.', 13, 10, '$'
TNoXms  db 'No HIMEM, or not 300 KB free above 1 MB - nothing was changed.', 13, 10, '$'
TGot    db '  the picture, above 1 MB, at ........ $'
TGateNo db 'The A20 gate would not open: no trip. HIMEM has its memory back.', 13, 10, '$'
TKeys   db 13, 10, '  the picture rolls up the screen - Esc stops it', 13, 10
        db '  a key to begin', 13, 10, '$'
TSetNo  db 'The card refused the mode: 4F02h did not answer 004Fh.', 13, 10, '$'
TTimed1 db 13, 10, '  a hundred copies of the screen ..... $'
TTimed2 db ' ticks of the BIOS clock', 13, 10
        db '  a copy is 480 lines of 640 bytes:      307200 bytes', 13, 10, '$'
TRate   db '  that is about ...................... $'
TRate2  db ' screens a second', 13, 10, '$'
TQuick  db '  under a tick: faster than the clock can tell', 13, 10, '$'
THex    db 'h', 13, 10, '$'

; ---- the routines: lesson 29's ------------------------------------------------
;  In C:   fputs(dx, stdout);
Puts:   mov  ah, 9              ; AH = 9: write a string, up to the '$'
        int  21h
        ret

;  In C:   printf("%lu", eax);       lesson 29's, not one DIV in it
Dec32:  xor  cx, cx             ; CX = 0: no digits yet
.d:     mov  ebx, eax           ; EBX = n
        mov  edx, 0CCCCCCCDh    ; EDX = 2^35 / 10, rounded up
        mul  edx                ; EDX:EAX = n * 2^35 / 10
        shr  edx, 3             ; EDX = q = n / 10
        lea  eax, [edx*4+edx]   ; EAX = q * 5
        add  eax, eax           ; EAX = q * 10
        sub  ebx, eax           ; EBX = n - q*10: the last digit
        push bx                 ; kept: the digits come out last first
        inc  cx                 ; one more digit
        mov  eax, edx           ; EAX = q: what is left
        test eax, eax
        jnz  .d
.p:     pop  dx                 ; DL = a digit, the first one first
        add  dl, '0'            ; DL = '0'..'9'
        mov  ah, 2              ; AH = 2: write one character
        int  21h
        loop .p
        ret

;  In C:   printf("%08lX", eax);
Hex32:  mov  cx, 8              ; CX = 8 digits: all of EAX
.four:                          ; (in here with CX set: fewer digits)
.top:   rol  eax, 4             ; the top four bits round to the bottom
        push eax
        and  al, 0Fh            ; AL = those four bits: 0..15
        add  al, '0'            ; AL = '0'..'9', or past '9'
        cmp  al, '9'
        jbe  .put
        add  al, 'A' - '9' - 1  ; 10..15 land on 'A'..'F'
.put:   mov  dl, al
        mov  ah, 2
        int  21h
        pop  eax
        loop .top
        ret

;  The 21st address wire: BL = FFh if the gate is SHUT. Lesson 29's.
A20Test:
        cli
        push ds
        push es
        xor  ax, ax
        mov  ds, ax             ; DS = 0000h
        dec  ax                 ; AX = FFFFh
        mov  es, ax             ; ES = FFFFh
        mov  si, 0500h          ; DS:SI = 00500h
        mov  di, 0510h          ; ES:DI = 100500h, if the wire is let through
        mov  al, [si]
        push ax
        mov  al, [es:di]
        push ax
        mov  byte [si], 00h
        mov  byte [es:di], 0FFh
        mov  bl, [si]           ; BL = FFh if they are one byte
        pop  ax
        mov  [es:di], al
        pop  ax
        mov  [si], al
        pop  es
        pop  ds
        sti
        ret

;  The gate, by the keyboard chip: AH = DFh opens it, DDh shuts it.
KbcWait:
        in   al, 64h            ; AL = the controller's status
        test al, 2              ; still full?
        jnz  KbcWait
        ret
A20Set: cli
        call KbcWait
        mov  al, 0D1h           ; D1h: the next byte is for the output port
        out  64h, al
        call KbcWait
        mov  al, ah             ; AL = DFh or DDh
        out  60h, al
        call KbcWait
        sti
        ret

; ---- the beam goes back up: draw nothing it is drawing -------------------------
;  Bit 3 of 3DAh is 1 while the beam goes back to the top. Wait for the end of
;  one, then the start of the next: the whole of it is ours.
Retrace:
        mov  dx, 3DAh
.r1:    in   al, dx
        test al, 8
        jnz  .r1
.r2:    in   al, dx
        test al, 8
        jz   .r2
        ret

; ============================================================================
;  Blit - the picture onto the screen, a line at a time, by the pitch.
; ============================================================================
;  In C:
;      dst = lfb;  k = first;
;      for (y = 0; y < 480; y++) {
;          memcpy(dst, picture + k * 640, 640);
;          dst += pitch;                       /* NOT += 640 */
;          if (++k == 480) k = 0;              /* the picture rolls */
;      }
;  In:  EBP = the picture's line the screen starts with
;
;  NEW: REP MOVSD with 32-bit addresses. MOVSD copies a double word from
;  DS:ESI to ES:EDI and moves both on by four; REP does it ECX times. In a
;  16-bit program FASM writes 66h (the double word) and 67h (ESI, EDI and
;  ECX instead of SI, DI and CX) in front of it - Max Muster's "DB 67h", put
;  there by the assembler. No segment prefix: DS and ES are its defaults,
;  and both are ours, 4 GB long. Flags: none. The trap: the direction flag -
;  CLD, or it walks downwards.
Blit:   pushad
        mov  edi, [Lfb]         ; EDI = the frame buffer's address...
        sub  edi, [Base]        ;  ...less our start: ES:EDI is the buffer
        mov  ebx, ebp           ; EBX = the picture's line for the screen's first
        xor  edx, edx           ; EDX = y, the screen's line
.line:  imul esi, ebx, 640      ; ESI = that line's offset in the picture
        add  esi, [Phys]        ; + the picture's address
        sub  esi, [Base]        ; - our start: DS:ESI is the line
        push edi
        mov  ecx, 640/4         ; ECX = 160 double words: one line
        rep  movs dword [edi], [esi]
        pop  edi
        add  edi, [Pitch]       ; the screen's next line: a PITCH further
        inc  ebx                ; the picture's next line...
        cmp  ebx, 480
        jb   .same
        xor  ebx, ebx           ;  ...round to its first after its last
.same:  inc  edx                ; y++
        cmp  edx, 480
        jb   .line
        popad
        ret

; ---- is this a 386? -------------------------------------------------------------
        include '..\..\ENGINE\E_CPU.INC'

; ---- the program ----------------------------------------------------------------
Boot:   call NEED386            ; an 8086 or 286 is told, and goes back to DOS
        cld                     ; MOVS walks upwards
        mov  dx, Head1
        call Puts

; ============================================================================
;  1. THE MODE - asked for by its size
; ============================================================================
;  VESAINFO's walk down the list, stopping at the first mode that is a
;  graphics mode this monitor can show, with a linear frame buffer, 640 x
;  480 at 8 bits a pixel. Attributes bit 0: supported; bit 4: graphics;
;  bit 7: a linear frame buffer. All three: 91h.
        mov  dword [VbeInfo], 'VBE2'    ; "answer as VBE 2"
        mov  di, VbeInfo                ; ES:DI = where the answer goes
        mov  ax, 4F00h                  ; VBE: tell me about the card
        int  10h
        cmp  ax, 004Fh
        je   .list
        mov  dx, TNoVbe
        call Puts
        jmp  Done
.list:  mov  eax, dword [VbeInfo+0Eh]   ; the list's far address
        mov  [ListPtr], eax
.find:  lfs  si, [ListPtr]              ; FS:SI = the next number in the list
        mov  cx, [fs:si]                ; CX = a mode
        cmp  cx, 0FFFFh                 ; the end, and none was ours?
        jne  .ask
        mov  dx, TNoMode
        call Puts
        jmp  Done
.ask:   add  word [ListPtr], 2          ; a word further, for next time
        push cx
        mov  di, ModeInfo
        mov  ax, 4F01h                  ; VBE: tell me about mode CX
        int  10h
        pop  cx
        cmp  ax, 004Fh
        jne  .find
        mov  al, [ModeInfo+00h]         ; the attributes
        and  al, 91h                    ; supported, graphics, linear
        cmp  al, 91h                    ; all three?
        jne  .find
        cmp  word [ModeInfo+12h], 640   ; the width
        jne  .find
        cmp  word [ModeInfo+14h], 480   ; the height
        jne  .find
        cmp  byte [ModeInfo+19h], 8     ; the bits a pixel
        jne  .find
        or   cx, 4000h                  ; + the bit that asks for the buffer
        mov  [OurMode], cx
        mov  eax, dword [ModeInfo+28h]  ; where the buffer is
        mov  [Lfb], eax
        movzx eax, word [ModeInfo+10h]  ; BytesPerScanLine: the pitch
        mov  [Pitch], eax

        mov  dx, TMode                  ; and what was found, written out
        call Puts
        movzx eax, word [OurMode]
        shl  eax, 16                    ; Hex32 writes eight digits: these
        mov  cx, 4                      ;  four are the top half's
        call Hex32.four
        mov  dx, THex
        call Puts
        mov  dx, TPitch
        call Puts
        mov  eax, [Pitch]
        call Dec32
        mov  dx, CrLf
        call Puts
        mov  dx, TLfb
        call Puts
        mov  eax, [Lfb]
        call Hex32
        mov  dx, THex
        call Puts

; ============================================================================
;  2. THE PROCESSOR, A PICTURE'S WORTH OF MEMORY, AND THE GATE
; ============================================================================
;  Lesson 29's: real mode must be ours (SMSW), HIMEM lends the memory above
;  1 MB - 300 KB is 307200 bytes, one picture - and the 21st wire is opened.
        smsw ax                 ; AX = the low half of CR0
        test al, 1              ; PE: 1 = a memory manager's V86
        jz   .real
        mov  dx, TV86
        call Puts
        jmp  Done
.real:  mov  ax, 4300h          ; HIMEM, are you there?
        int  2Fh
        cmp  al, 80h
        jne  .noxms
        push es
        mov  ax, 4310h          ; where do I call you?
        int  2Fh                ; ES:BX = HIMEM's entry
        mov  word [Xms], bx
        mov  word [Xms+2], es
        pop  es
        mov  ah, 09h            ; a block, please
        mov  dx, 300            ; of 300 KB: 307200 bytes, 640 x 480
        call dword [Xms]        ; AX = 1: given; DX = its handle
        cmp  ax, 1
        je   .got
.noxms: mov  dx, TNoXms
        call Puts
        jmp  Done
.got:   mov  [Handle], dx
        mov  ah, 0Ch            ; lock it, and say where it is
        call dword [Xms]        ; DX:BX = its address
        cmp  ax, 1
        jne  Free
        mov  word [Phys], bx
        mov  word [Phys+2], dx
        mov  dx, TGot
        call Puts
        mov  eax, [Phys]
        call Hex32
        mov  dx, THex
        call Puts

        call A20Test            ; BL = FFh: shut
        mov  [Shut], bl         ; kept: given back as it was found
        mov  ah, 0DFh           ; open it
        call A20Set
        call A20Test
        cmp  bl, 0FFh           ; still shut?
        jne  Trip
        mov  dx, TGateNo
        call Puts
        jmp  Unlock

; ============================================================================
;  3. THE TRIP - DS and ES come back 4 GB long
; ============================================================================
;  Lesson 29's table and trip, with one change: DS gets line 18h too. While
;  DS is flat, an offset in it is an address, not an offset in our segment -
;  so the one memory read in protected mode, our segment for the way back,
;  goes through CS, whose line 08h starts where we do.
Trip:   xor  eax, eax
        mov  ax, cs
        shl  eax, 4             ; EAX = CS * 16: our first byte, as an address
        mov  [Base], eax
        mov  word [Gdt+08h+2], ax       ; code: the start, bits 0-15
        mov  word [Gdt+10h+2], ax       ; data: the same
        shr  eax, 16            ; AL = bits 16-23
        mov  byte [Gdt+08h+4], al
        mov  byte [Gdt+10h+4], al
        mov  eax, [Base]
        add  eax, Gdt           ; the table's address: our start + its offset
        mov  dword [GdtPtr+2], eax
        mov  [RealCs], cs

        cli                     ; no interrupts: their vectors mean nothing there
        lgdt [GdtPtr]
        mov  eax, cr0
        or   al, 1              ; PE = 1
        mov  cr0, eax           ; PROTECTED MODE - after the next jump
        jmp  08h:.pm
.pm:    mov  ax, 18h            ; line 18h: start 0, length 4 GB
        mov  ds, ax             ; DS's hidden part: 4 GB
        mov  es, ax             ; ES's the same
        mov  eax, cr0
        and  al, 0FEh           ; PE = 0
        mov  cr0, eax           ; REAL MODE - after the next jump
        push word [cs:RealCs]   ; through CS: DS is flat just now
        push word .rm
        retf
.rm:    mov  ax, cs             ; DS = ES = our segment, a real-mode load:
        mov  ds, ax             ;  the start back to CS * 16, the length
        mov  es, ax             ;  left at 4 GB. Max Muster's two segments
        sti                     ; interrupts back: DOS, the BIOS, the clock

; ============================================================================
;  4. THE PICTURE - drawn above 1 MB, with DS and no prefix
; ============================================================================
;  In C:
;      for (y = 0; y < 480; y++)
;          for (x = 0; x < 640; x++)
;              pic[y*640 + x] = (x % 64 == 0 || y % 64 == 0 || x == 639 || y == 479)
;                             ? 15                          /* the grid, white */
;                             : 32 + (((x-320)^2 + (y-240)^2) / 1024) % 64;
;  The grid is the pitch's test: one line copied a few bytes wrong and its
;  white lines no longer stand straight.
        mov  edi, [Phys]        ; EDI = the picture's address...
        sub  edi, [Base]        ;  ...less our start: DS:EDI is the picture
        xor  ebx, ebx           ; EBX = y
.row:   mov  eax, ebx
        sub  eax, 240           ; EAX = y - 240
        imul eax, eax           ; EAX = (y-240)^2
        mov  esi, eax           ; ESI = it, for the whole row
        xor  ecx, ecx           ; ECX = x
.px:    mov  eax, ecx
        sub  eax, 320           ; EAX = x - 320
        imul eax, eax           ; EAX = (x-320)^2
        add  eax, esi           ; + (y-240)^2: the distance, squared
        shr  eax, 10            ; / 1024: rings wide enough not to shimmer
        and  al, 63             ; % 64: round the band of colours
        add  al, 32             ; the palette's rainbow starts at 32
        test ecx, 63            ; x % 64 == 0?
        jz   .white
        test ebx, 63            ; y % 64 == 0?
        jz   .white
        cmp  ecx, 639           ; the right edge?
        je   .white
        cmp  ebx, 479           ; the bottom edge?
        jne  .put
.white: mov  al, 15
.put:   mov  [edi], al          ; the pixel, above 1 MB - DS, no prefix
        inc  edi
        inc  ecx                ; x++
        cmp  ecx, 640
        jb   .px
        inc  ebx                ; y++
        cmp  ebx, 480
        jb   .row

        mov  dx, TKeys
        call Puts
        mov  ah, 0              ; a key to begin
        int  16h

; ============================================================================
;  5. THE MODE SET, AND THE PICTURE ROLLING - a frame a beam
; ============================================================================
        mov  ax, 4F02h          ; VBE: set a mode
        mov  bx, [OurMode]      ; BX = 640 x 480 x 8, + 4000h: the buffer
        int  10h
        cmp  ax, 004Fh
        je   .shown
        mov  dx, TSetNo
        call Puts
        jmp  Give
.shown: xor  ebp, ebp           ; EBP = K: the picture's line at the top
.frame: call Retrace            ; while the beam goes back up...
        call Blit               ; ...the whole screen, by the pitch
        add  ebp, 2             ; K += 2: two lines a frame
        cmp  ebp, 480
        jb   .key
        sub  ebp, 480           ; round
.key:   mov  ah, 1              ; a key waiting?
        int  16h
        jz   .frame
        mov  ah, 0
        int  16h                ; AL = the key
        cmp  al, 27             ; Esc?
        jne  .frame

; ============================================================================
;  6. WHAT A SCREEN COSTS - a hundred copies, timed by the BIOS's clock
; ============================================================================
;  The clock ticks 18.2 times a second: 0040:006Ch counts them. Wait for a
;  tick to start, copy a hundred times with no wait for the beam, and count
;  the ticks. A hundred screens in T ticks is 100 * 18.2 / T = 1820 / T a
;  second. FS reads the clock: DS and ES are busy being ours.
        mov  ax, 40h
        mov  fs, ax             ; FS = the BIOS's data
        mov  ax, [fs:6Ch]       ; AX = the tick now
.align: cmp  ax, [fs:6Ch]       ; wait for the next one to begin
        je   .align
        mov  ax, [fs:6Ch]
        mov  [T0], ax           ; the start, on a tick's edge
        mov  cx, 100            ; CX = a hundred copies
.burst: call Blit
        loop .burst
        mov  ax, [fs:6Ch]
        sub  ax, [T0]           ; AX = ticks gone by
        mov  [Ticks], ax

        mov  ax, 3              ; text mode
        int  10h
        mov  dx, TTimed1
        call Puts
        movzx eax, word [Ticks]
        call Dec32
        mov  dx, TTimed2
        call Puts
        cmp  word [Ticks], 0
        jne  .rate
        mov  dx, TQuick
        call Puts
        jmp  Give
.rate:  mov  dx, TRate
        call Puts
        mov  ax, 1820           ; 100 screens * 18.2 ticks a second
        xor  dx, dx             ; DX:AX = 1820
        div  word [Ticks]       ; AX = 1820 / T: screens a second
        movzx eax, ax
        call Dec32
        mov  dx, TRate2
        call Puts

; ============================================================================
;  7. EVERYTHING GIVEN BACK
; ============================================================================
Give:   cmp  byte [Shut], 0FFh  ; was the gate shut when we came?
        jne  Unlock
        mov  ah, 0DDh           ; shut it again
        call A20Set
Unlock: mov  ah, 0Dh            ; unlock the block
        mov  dx, [Handle]
        call dword [Xms]
Free:   mov  ah, 0Ah            ; and give it back to HIMEM
        mov  dx, [Handle]
        call dword [Xms]
Done:   mov  ax, 4C00h          ; back to DOS
        int  21h

; ---- the data ---------------------------------------------------------------
ListPtr dd 0                    ; the mode list: offset, then segment
OurMode dw 0                    ; 640 x 480 x 8, + 4000h
Lfb     dd 0                    ; the frame buffer's address
Pitch   dd 0                    ; bytes from one screen line to the next
Xms     dd 0                    ; HIMEM's entry: offset, then segment
Handle  dw 0                    ; HIMEM's number for our block
Phys    dd 0                    ; the picture's address, above 1 MB
Shut    db 0                    ; FFh if the gate was shut when we came
Base    dd 0                    ; CS * 16: our first byte, as an address
RealCs  dw 0                    ; our segment, for the way back
T0      dw 0                    ; the tick the timing began on
Ticks   dw 0                    ; ticks a hundred copies took

; ---- the table: lesson 29's four lines ---------------------------------------------
        align 8
Gdt     dw 0, 0, 0, 0                   ; 00h: empty, by the rules
        dw 0FFFFh, 0                    ; 08h: our code, 64K...
        db 0, 9Ah, 00h, 0               ;  ...the start filled in at run time
        dw 0FFFFh, 0                    ; 10h: our data, 64K...
        db 0, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 18h: FLAT - start 0, all 4 GB
        db 0, 92h, 0CFh, 0
GdtPtr: dw 4*8-1                ; the table's length less one
        dd 0                    ; and its address, filled in at run time

; ---- the answers: 512 bytes for the card, 256 for a mode ---------------------
VbeInfo  rb 512
ModeInfo rb 256
