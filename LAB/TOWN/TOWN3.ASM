; ============================================================================
;  TOWN3.ASM - Lesson 2D, step 3. Step 2's town, and pictures on its walls
;  and roofs: a picture to each material, and the picture repeating.
;
;      FASM TOWN3.ASM TOWN3.COM
;      TOWN3               reads TOWN.OBJ, TOWN.MTL and the BMPs it names
;      TOWN3 NAME.OBJ      reads another
;
;  FOUR NEW THINGS:
;
;      map_Kd FLATS1.BMP    a picture to EACH material now, not one for all:
;                           up to eight, 64 x 64 each, side by side in memory
;      vt 10.000 12.000     u and v past 1: the picture REPEATS. One picture
;                           is one floor of windows; a wall of twelve floors
;                           has v from 0 to 12 and the picture twelve times
;                           up it. The texel is (u, v) with the whole
;                           pictures dropped - an AND with 63, the last six
;                           bits of a number that counts in 64ths
;      the tables above 64K TOWN.OBJ is 1500 corners and 2300
;                           triangles; with the program and seven pictures
;                           they do not fit in our 64K. DS reaches 4 GB
;                           since lesson 2B's trip, so the tables go in the
;                           memory just above us, from DS:10000h - the trip
;                           comes FIRST now, before the file is read
;      frames a second      counted against the BIOS's clock, and shown: how
;                           much town a 386 draws, measured, not guessed
;
;  ONE PALETTE FOR THE TOWN. The DAC holds 256 colours, and every BMP
;  brings a palette of its own. TownGen gives all seven pictures the SAME
;  sixteen colours, so the first picture's palette serves them all: a
;  texel is a number 0..15, and its eight lights are DAC registers
;  texel * 8 to texel * 8 + 7. The plain materials come after them:
;  material m is colour 16 + m.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER:
;
;      A PIXEL HAS A DEPTH. The picture is 307200 pixels; to know which face
;      is in front at each of them, the machine keeps a second picture -
;      of numbers, how near the face drawn at that pixel is: 614400 bytes,
;      more than the 640K DOS has. The 8086 could not hold it; on the 386
;      it is 600 KB above the megabyte, cleared every frame.
;
;  WHAT IS BORROWED: step 2 whole, and lesson 2C's CUBE3.ASM for the picture.
;
;  Owlos - legacy software modernization - https://owlos.sk
; ============================================================================
format binary as 'com'
        org  100h

SCRW    = 640                   ; the screen, as lesson 2B set it
SCRH    = 480
FOCAL   = 440                   ; lesson 2B's lens: 72 degrees across
MAXV    = 8192                  ; the most corners this reader keeps
MAXT    = 8192                  ; the most triangles
MAXC    = 16                    ; the most corners in one face
MAXM    = 15                    ; the most materials, and usemtl names
NAMELEN = 16                    ; a name's room: 15 letters and a 0
MAXVT   = 1024                  ; the most picture points
MAXVN   = 128                   ; the most normals
MAXPIC  = 8                     ; the most pictures...
PICSZ   = 64                    ; ...each 64 x 64 texels
PICCOLS = 16                    ; their colours: 0..15, one palette
SHADES  = 8                     ; every colour in eight lights
LNONE   = 5                     ; the light on a face with no normal
SUNX    = -205                  ; where the sun is, a unit long, in 1024ths:
SUNY    = 870                   ;  high, a little to the left, and in front
SUNZ    = 492
WMAX    = 65000                 ; w at the nearest a corner can come
NOVT    = 0FFFFh                ; a corner with no picture point
NOVN    = 0FFFFh                ; a corner with no normal
BUFSZ   = 512                   ; DOS reads the file this much at a time
LINEMAX = 200                   ; the longest line kept; the rest is dropped
C_SKY   = 248                   ; the colours: the sky high up...
C_GREY  = 249                   ;  ...a face of no material
C_BG    = 250                   ;  ...the sky near the horizon
C_FIELD = 251                   ;  ...the land out to the horizon
C_WIRE  = 252                   ;  ...the wire
C_SHADE = 253                   ;  ...the letters' shadow
C_TEXT  = 254                   ;  ...the letters

        jmp  Boot               ; over the data and the routines

; ---- the text ---------------------------------------------------------------
CrLf    db 13, 10, '$'
TDflt   db 'TOWN.OBJ', 0        ; the file, when the command line names none
WVt     db 'vt ', 0             ; the words this reader looks for
WVn     db 'vn ', 0
WMapKd  db 'map_Kd ', 0
WMtllib db 'mtllib ', 0
WUsemtl db 'usemtl ', 0
WNewmtl db 'newmtl ', 0
WKd     db 'Kd ', 0
TBadVt  db ': a vt line needs two numbers', 13, 10, '$'
TBadVn  db ': a vn line needs three numbers', 13, 10, '$'
TBadT   db ': a face names a picture point that is not there', 13, 10, '$'
TBadN   db ': a face names a normal that is not there', 13, 10, '$'
TFullVt db ': more picture points than this reader keeps (1024)', 13, 10, '$'
TFullVn db ': more normals than this reader keeps (128)', 13, 10, '$'
TNoBmp  db 'Cannot open the picture: $'
TBadBmp db ' is not an uncompressed 8-bit BMP, 64 x 64, of 16 colours at most.', 13, 10, '$'
TManyP  db 'More pictures than this reader keeps (8): $'
TKdOnly db 'Those faces take their Kd instead. A key.$'
TNoMtl  db 'Cannot open the materials: $'
TNoMtl2 db ' - the faces stay grey.', 13, 10, 'A key.$'
TBadKd  db ' of the MTL: a Kd line needs three numbers', 13, 10, '$'
TFullM  db ' of the MTL: more materials than this reader keeps (15)', 13, 10, '$'
TFullU  db ': more usemtl names than this reader keeps (15)', 13, 10, '$'
TColM   db 'THE MATERIALS    their pictures, map_Kd$'
TKdOwn  db '(its Kd)$'
TNoFile db 'Cannot open the file: $'
TLine   db 'line $'
TBadV   db ': a v line needs three numbers', 13, 10, '$'
TBadF   db ': a face names a corner that is not there', 13, 10, '$'
TFew    db ': a face needs three corners at least', 13, 10, '$'
TFullV  db ': more corners than this reader keeps (4096)', 13, 10, '$'
TFullT  db ': more triangles than this reader keeps (4096)', 13, 10, '$'
TNone   db 'No faces in the file: nothing to draw.', 13, 10, '$'
THead   db ' - the tables, read with DOS a line at a time', 13, 10, '$'
TLines  db ' lines: $'
TCnV    db ' v, $'
TCnT    db ' vt, $'
TCnN    db ' vn, $'
TCnF    db ' f = $'
TTris   db ' triangles; $'
TSkip   db ' lines skipped', 13, 10, '$'
TColV   db 'THE CORNERS, v          x       y       z$'
TColF   db 'THE TRIANGLES   v/vt each corner  light$'
TMore   db '   ... and more$'
TKey    db 'a key: the town in 640 x 480       Esc: back to DOS$'
TNoVbe  db 'This card has no VESA BIOS: 4F00h was not answered.', 13, 10, '$'
TNoMode db 'The card offers no 640 x 480 x 8 with a linear frame buffer.', 13, 10, '$'
TV86    db 'Virtual 8086: a memory manager owns the processor, not us.', 13, 10, '$'
TNoRoom db 'Not memory enough above the program for the tables (270 KB).', 13, 10, '$'
TNoXms  db 'No HIMEM, or not 900 KB free above 1 MB.', 13, 10, '$'
TGateNo db 'The A20 gate would not open.', 13, 10, '$'
TSetNo  db 'The card refused the mode: 4F02h did not answer 004Fh.', 13, 10, '$'
TGap    db '   ', 0
TCapV   db ' corners   ', 0
TCapT   db ' triangles   ', 0
TCapP   db ' pictures', 0
TFps    db ' frames a second   ', 0
TDrawn  db ' triangles face us', 0
THelp   db 'W wire   SPACE stop   UP DOWN nearer   PGUP PGDN higher   ESC DOS', 0

; ---- writing in text mode -------------------------------------------------------
;  In C:   fputs(dx, stdout);
Puts:   mov  ah, 9              ; AH = 9: write a string, up to the '$'
        int  21h
        ret

;  In C:   putchar(dl);
PutChr: mov  ah, 2              ; AH = 2: write one character
        int  21h
        ret

;  The cursor to row DH, column DL.
Cursor: mov  ah, 2              ; BIOS: set the cursor
        xor  bh, bh             ; on page 0
        int  10h
        ret

;  In C:   p += sprintf(p, "%lu", eax);    DI = p
;  NEW, from lesson 29's Dec32: the same digits, last first, but with DIV -
;  a 386 divides a 32-bit number in one instruction.
NumStr: push cx
        xor  cx, cx             ; CX = 0: no digits yet
        mov  ebx, 10            ; EBX = the base
.d:     xor  edx, edx           ; EDX:EAX = n
        div  ebx                ; EAX = n / 10, EDX = the last digit
        push dx                 ; kept: the digits come out last first
        inc  cx
        test eax, eax           ; anything left?
        jnz  .d
.p:     pop  ax
        add  al, '0'            ; AL = '0'..'9'
        mov  [di], al
        inc  di
        loop .p
        pop  cx
        ret

;  In C:   printf("%*ld", cx, eax);   a signed number, right-aligned in CX
PutNum: mov  di, NumBuf         ; the digits go here first
        test eax, eax
        jns  .pos
        neg  eax                ; EAX = |n|
        mov  byte [di], '-'
        inc  di
.pos:   call NumStr
        mov  byte [di], '$'     ; DOS's end of a string
        mov  ax, di
        sub  ax, NumBuf         ; AX = characters made
.sp:    cmp  ax, cx             ; still short of the width?
        jae  .out
        push ax
        mov  dl, ' '
        call PutChr             ; a space in front
        pop  ax
        inc  ax
        jmp  .sp
.out:   mov  dx, NumBuf
        jmp  Puts

;  In C:   printf("%8.3f", eax / 1024.0);   a fixed-point number, as decimals
PutFix: mov  ebx, eax           ; EBX = n, kept for its sign
        test eax, eax
        jns  .abs
        neg  eax                ; EAX = |n|
.abs:   mov  edx, eax
        and  edx, 1023          ; EDX = the fraction, in 1024ths
        imul edx, 1000          ; * 1000...
        add  edx, 512           ; ...rounded...
        shr  edx, 10            ; ...EDX = the fraction in 1000ths: 0..1000
        shr  eax, 10            ; EAX = the whole units
        cmp  edx, 1000          ; rounded up to a whole one?
        jb   .ok
        sub  edx, 1000
        inc  eax
.ok:    push edx
        mov  cx, 4              ; the whole part, sign and all, in 4 columns
        test ebx, ebx
        jns  .w
        test eax, eax           ; a minus with no whole units: -0.5
        jnz  .neg
        mov  dx, TMinus0
        call Puts
        jmp  .f
.neg:   neg  eax                ; PutNum writes the minus itself
.w:     call PutNum
.f:     mov  dl, '.'
        call PutChr
        pop  eax                ; EAX = the 1000ths
        mov  bl, 100
        div  bl                 ; AL = hundreds of 1000ths, AH = the rest
        push ax
        add  al, '0'
        mov  dl, al
        call PutChr
        pop  ax
        mov  al, ah
        xor  ah, ah
        mov  bl, 10
        div  bl                 ; AL = the tens, AH = the units
        push ax
        add  al, '0'
        mov  dl, al
        call PutChr
        pop  ax
        add  ah, '0'
        mov  dl, ah
        jmp  PutChr
TMinus0 db '  -0$'

; ============================================================================
;  THE FILE - a line at a time
; ============================================================================
;  DOS reads 512 bytes into Buf; GetLine takes them a character at a time
;  into Text until the line feed, and reads again when Buf runs out.
;
;  In C:   if (!fgets(line, LINEMAX, f)) return EOF;
;  Out: Text = the line, its CR and LF dropped, a tab made a space, ended
;       by 0; CF = 1 at the end of the file, with nothing read.
GetLine:
        mov  di, Text           ; DI = where the line goes
        mov  byte [Got], 0      ; nothing read yet
.ch:    mov  si, [BufPos]
        cmp  si, [BufLen]       ; anything left in the buffer?
        jb   .take
        mov  ah, 3Fh            ; DOS: read from a file
        mov  bx, [Fh]           ; BX = its handle
        mov  cx, BUFSZ          ; CX = up to 512 bytes
        mov  dx, Buf            ; DS:DX = into the buffer
        int  21h                ; AX = how many came
        jc   .end
        test ax, ax             ; none: the end of the file
        jz   .end
        mov  [BufLen], ax
        xor  si, si
.take:  mov  al, [Buf+si]       ; AL = the next character
        inc  si
        mov  [BufPos], si
        mov  byte [Got], 1
        cmp  al, 10             ; LF: the line is over
        je   .done
        cmp  al, 13             ; CR: not kept
        je   .ch
        cmp  al, 9              ; a tab counts as a space
        jne  .keep
        mov  al, ' '
.keep:  cmp  di, Text+LINEMAX   ; room left?
        jae  .ch                ; no: the end of a long line is dropped
        mov  [di], al
        inc  di
        jmp  .ch
.end:   cmp  byte [Got], 0      ; the last line, with no LF after it?
        jne  .done
        stc                     ; CF = 1: nothing more
        ret
.done:  mov  byte [di], 0
        inc  word [LineNo]
        clc
        ret

;  Past the spaces at DS:SI.
SkipSp: cmp  byte [si], ' '
        jne  .out
        inc  si
        jmp  SkipSp
.out:   ret

; ============================================================================
;  TEXT INTO NUMBERS - the lesson's physical fact
; ============================================================================
;  In C:   n = strtol(si, &si, 10);
;  Out: EAX = the number, SI past it; CF = 1 if there was no digit.
;  A digit's code less '0' is its value: '7' is 37h, 37h - 30h = 7.
Whole:  call SkipSp
        xor  ebx, ebx           ; EBX = the number so far
        xor  cl, cl             ; CL = 1: a minus
        cmp  byte [si], '-'
        jne  .first
        inc  cl
        inc  si
.first: movzx eax, byte [si]
        sub  al, '0'            ; AL = the digit's value - or past 9
        cmp  al, 9              ; not a digit at all?
        ja   .none
.d:     imul ebx, 10            ; the number so far, one place to the left
        add  ebx, eax           ; + this digit
        inc  si
        movzx eax, byte [si]
        sub  al, '0'
        cmp  al, 9
        jbe  .d
        mov  eax, ebx
        test cl, cl
        jz   .pos
        neg  eax
.pos:   clc
        ret
.none:  stc
        ret

;  In C:   n = (long)round(strtod(si, &si) * 1024);   with no floating point
;  Out: EAX = the number in 1024ths, SI past it; CF = 1 if no digit.
;
;  "-1.250000": the whole part, 1, the fraction 250000 over 1000000, both
;  counted as the digits come. Then 1 * 1024 + 250000 * 1024 / 1000000 =
;  1280, and the minus: -1280. Six decimals are kept; more are passed over.
Number: call SkipSp
        mov  byte [Minus], 0
        mov  byte [Digits], 0
        cmp  byte [si], '-'
        jne  .plus
        mov  byte [Minus], 1
        inc  si
        jmp  .whole
.plus:  cmp  byte [si], '+'
        jne  .whole
        inc  si
.whole: xor  ebx, ebx           ; EBX = the whole part
.wd:    movzx eax, byte [si]
        sub  al, '0'            ; AL = a digit's value
        cmp  al, 9
        ja   .point
        imul ebx, 10            ; one place to the left...
        add  ebx, eax           ; ...and the digit in
        mov  byte [Digits], 1
        inc  si
        jmp  .wd
.point: xor  ecx, ecx           ; ECX = the fraction's digits, as a number
        mov  edi, 1             ; EDI = what they are over: 1, 10, 100...
        cmp  byte [si], '.'
        jne  .make
        inc  si
.fd:    movzx eax, byte [si]
        sub  al, '0'
        cmp  al, 9
        ja   .make
        mov  byte [Digits], 1
        inc  si
        cmp  edi, 1000000       ; six kept already?
        jae  .fd                ;  then the rest are passed over
        imul ecx, 10            ; the fraction one place to the left...
        add  ecx, eax           ; ...and this digit in
        imul edi, 10            ; ...over ten times as much
        jmp  .fd
.make:  cmp  byte [Digits], 0
        je   .none
        shl  ebx, 10            ; the whole part * 1024
        mov  eax, ecx
        shl  eax, 10            ; the fraction's digits * 1024
        mov  edx, edi
        shr  edx, 1             ; + half the divisor: rounded, not cut
        add  eax, edx
        xor  edx, edx
        div  edi                ; EAX = digits * 1024 / 10^n: the 1024ths
        add  eax, ebx           ; + the whole part
        cmp  byte [Minus], 0
        je   .pos
        neg  eax
.pos:   clc
        ret
.none:  stc
        ret

; ============================================================================
;  THE OBJ FILE - the tables
; ============================================================================
;  In C:
;      while (fgets(line, ...)) {
;          if (line is "v x y z")         corner[nv++] = {x, y, z};
;          else if (line is "vt u v")     point[nvt++] = {u, v};
;          else if (line is "vn x y z")   normal[nvn++] = {x, y, z};
;          else if (line is "f a/ta/na b/tb/nb ...")
;              for (k = 1; k + 1 < n; k++)          /* the fan */
;                  tri[nt++] = {c[0], c[k], c[k+1], t[0], t[k], t[k+1],
;                               use, light(normal[na])};
;          else if (line is "mtllib NAME") strcpy(mtlfile, NAME);
;          else if (line is "usemtl NAME") use = the number of NAME;
;          else skipped++;
;      }
;  The tables are above 64K: every one of them is reached with a 32-bit
;  register, [TA+EBX*2], never [TA+BX].
ReadObj:
.line:  call GetLine            ; Text = the next line
        jnc  .look
        ret                     ; the end of the file
.look:  mov  si, Text
        call SkipSp
        mov  ax, [si]           ; AL, AH = its first two characters
        cmp  ax, 'v '           ; a corner?
        je   .v
        cmp  ax, 'f '           ; a face?
        je   .f
        mov  di, WVt            ; vt: a point in the picture
        call Is
        je   .vt
        mov  di, WVn            ; vn: which way a face looks
        call Is
        je   .vn
        mov  di, WMtllib        ; mtllib: where the materials are
        call Is
        je   .lib
        mov  di, WUsemtl        ; usemtl: what the next faces are made of
        call Is
        je   .use
        inc  word [NSkip]       ; anything else: # o s g ... passed over
        jmp  .line

; ---- vt u v: a point in the picture ------------------------------------------------
.vt:    mov  bx, [NVT]
        cmp  bx, MAXVT
        jb   .troom2
        mov  dx, TFullVt
        jmp  Fail
.troom2:
        call Number             ; u: 0 at the picture's left, 1 at its right
        jc   .badt
        push eax
        call Number             ; v: 0 at its BOTTOM, 1 at its top
        jc   .badt2
        movzx ebx, word [NVT]
        mov  [VV+ebx*4], eax
        pop  eax
        mov  [VU+ebx*4], eax
        inc  word [NVT]
        jmp  .line
.badt2: pop  eax
.badt:  mov  dx, TBadVt
        jmp  Fail

; ---- vn x y z: a normal, the way a face looks, a unit long -----------------------
.vn:    mov  bx, [NVN]
        cmp  bx, MAXVN
        jb   .nroom
        mov  dx, TFullVn
        jmp  Fail
.nroom: call Number             ; x
        jc   .badn
        push eax
        call Number             ; y
        jc   .badn2
        push eax
        call Number             ; z
        jc   .badn3
        movzx ebx, word [NVN]
        mov  [VNZ+ebx*4], eax
        pop  eax
        mov  [VNY+ebx*4], eax
        pop  eax
        mov  [VNX+ebx*4], eax
        inc  word [NVN]
        jmp  .line
.badn3: pop  eax
.badn2: pop  eax
.badn:  mov  dx, TBadVn
        jmp  Fail

; ---- mtllib NAME: the MTL file's name, kept for after the OBJ -------------------
.lib:   call SkipSp
        mov  di, MtlName
        mov  cx, 79             ; a DOS path's room
.lc:    lodsb
        cmp  al, ' '            ; the name ends at a space...
        je   .le
        test al, al             ; ...or with the line
        jz   .le
        stosb
        loop .lc
.le:    mov  byte [di], 0
        jmp  .line

; ---- usemtl NAME: the faces from here on are NAME's ---------------------------------
.use:   call SkipSp
        mov  di, NameNow
        call GetName            ; NameNow = the name, 0 to its 16th byte
        xor  bx, bx             ; BX = a usemtl name met already
.uf:    cmp  bx, [NUse]
        jae  .unew
        mov  si, NameNow
        mov  di, bx
        shl  di, 4              ; * 16: its place in UseNm
        add  di, UseNm
        mov  cx, NAMELEN
        repe cmpsb              ; the same 16 bytes?
        je   .uhave
        inc  bx
        jmp  .uf
.unew:  cmp  bx, MAXM
        jb   .uadd
        mov  dx, TFullU
        jmp  Fail
.uadd:  mov  si, NameNow        ; kept, as name number BX
        mov  di, bx
        shl  di, 4
        add  di, UseNm
        mov  cx, NAMELEN
        rep  movsb
        inc  word [NUse]
.uhave: mov  [UseNow], bl
        jmp  .line

; ---- v x y z: a corner -------------------------------------------------------
.v:     add  si, 2              ; past the "v "
        mov  bx, [NV]
        cmp  bx, MAXV           ; room for one more?
        jb   .vroom
        mov  dx, TFullV
        jmp  Fail
.vroom: call Number             ; x
        jc   .badv
        push eax
        call Number             ; y
        jc   .badv2
        push eax
        call Number             ; z
        jc   .badv3
        movzx ebx, word [NV]    ; EBX = this corner's place in the table
        mov  [VZ+ebx*4], eax
        pop  eax
        mov  [VY+ebx*4], eax
        pop  eax
        mov  [VX+ebx*4], eax
        inc  word [NV]
        jmp  .line
.badv3: pop  eax
.badv2: pop  eax
.badv:  mov  dx, TBadV
        jmp  Fail

; ---- f a/ta/na b/tb/nb ...: a face, cut into a fan of triangles -------------------
;  A corner is v, v/vt, v/vt/vn or v//vn: a point in space, and perhaps a
;  point in the picture and a normal.
.f:     add  si, 2              ; past the "f "
        mov  word [NCor], 0
.corn:  call Whole              ; EAX = a corner's number
        jc   .fan               ; no more numbers: the face is all here
        test eax, eax           ; less than nought: counted from the END
        jns  .one
        movzx edx, word [NV]
        lea  eax, [eax+edx+1]   ; EAX = nv + 1 + n: a number from one
.one:   dec  eax                ; from ONE in the file, from nought in the table
        movzx edx, word [NV]
        cmp  eax, edx           ; a corner that is there? (unsigned: below 0 too)
        jb   .ok
        mov  dx, TBadF
        jmp  Fail
.ok:    mov  bx, [NCor]
        cmp  bx, MAXC           ; more than this reader cuts? the rest dropped
        jae  .past
        add  bx, bx
        mov  [Cor+bx], ax       ; kept: the face's next corner
        mov  word [CorT+bx], NOVT       ; its picture point: none yet
        mov  word [CorN+bx], NOVN       ; its normal: none yet
        inc  word [NCor]
        cmp  byte [si], '/'     ; "v/...": more follows
        jne  .past
        inc  si
        cmp  byte [si], '/'     ; "v//vn": no picture point, a normal
        je   .norm
        push bx
        call Whole              ; EAX = the vt's number
        pop  bx
        jc   .past
        test eax, eax           ; counted from the end, as v can be
        jns  .t1
        movzx edx, word [NVT]
        lea  eax, [eax+edx+1]
.t1:    dec  eax
        movzx edx, word [NVT]
        cmp  eax, edx
        jb   .tok
        mov  dx, TBadT
        jmp  Fail
.tok:   mov  [CorT+bx], ax
        cmp  byte [si], '/'     ; "v/vt/vn": and a normal
        jne  .past
.norm:  inc  si                 ; past its '/'
        push bx
        call Whole              ; EAX = the vn's number
        pop  bx
        jc   .past
        test eax, eax
        jns  .n1
        movzx edx, word [NVN]
        lea  eax, [eax+edx+1]
.n1:    dec  eax
        movzx edx, word [NVN]
        cmp  eax, edx
        jb   .nok
        mov  dx, TBadN
        jmp  Fail
.nok:   mov  [CorN+bx], ax
.past:  cmp  byte [si], ' '     ; past the rest of this corner
        je   .corn
        cmp  byte [si], 0
        je   .fan
        inc  si
        jmp  .past
.fan:   cmp  word [NCor], 3     ; three corners at least
        jae  .cut
        mov  dx, TFew
        jmp  Fail
.cut:   inc  word [NFace]
        movzx ebx, word [CorN]  ; the face is flat: its first corner's
        call Light              ;  normal says its light, once
        mov  [LNow], al
        mov  cx, 1              ; CX = k: the fan's triangles are 0, k, k+1
.tri:   movzx ebx, word [NT]    ; EBX = the triangle's place
        cmp  bx, MAXT
        jb   .troom
        mov  dx, TFullT
        jmp  Fail
.troom: mov  di, cx
        add  di, di             ; DI = corner k, in words
        mov  ax, [Cor]
        mov  [TA+ebx*2], ax     ; its first corner: always the face's first
        mov  ax, [Cor+di]
        mov  [TB+ebx*2], ax     ; its second: corner k
        mov  ax, [Cor+di+2]
        mov  [TC+ebx*2], ax     ; its third: corner k + 1
        mov  ax, [CorT]         ; their three picture points
        mov  [UA+ebx*2], ax
        mov  ax, [CorT+di]
        mov  [UB+ebx*2], ax
        mov  ax, [CorT+di+2]
        mov  [UC+ebx*2], ax
        mov  al, [UseNow]
        mov  [TM+ebx], al       ; the usemtl name it is made of
        mov  al, [LNow]
        mov  [TL+ebx], al       ; and its light
        inc  word [NT]
        inc  cx
        mov  ax, cx
        inc  ax
        cmp  ax, [NCor]         ; k + 1 still a corner of the face?
        jb   .tri
        jmp  .line

;  The light on a face: how straight the sun shines at it - the DOT
;  PRODUCT of two unit arrows, the cosine of the angle between them.
;  In C:
;      cos = (nx*SUNX + ny*SUNY + nz*SUNZ) / 1024;     /* -1024..1024 */
;      light = ((cos + 1024) * 7 + 1024) / 2048;        /* 0..7, rounded */
;  Facing the sun, 7; facing away, 0; edge on to it, half way. The sun
;  stands still over the town: the light is worked out once, here, and the
;  eye goes round. In: EBX = the normal, or NOVN. Out: AL = the light.
Light:  mov  al, LNONE
        cmp  bx, NOVN           ; no normal: a middling light
        je   .out
        mov  eax, [VNX+ebx*4]
        imul eax, SUNX          ; nx * sx...
        mov  ecx, [VNY+ebx*4]
        imul ecx, SUNY          ; + ny * sy...
        add  eax, ecx
        mov  ecx, [VNZ+ebx*4]
        imul ecx, SUNZ          ; + nz * sz
        add  eax, ecx
        sar  eax, 10            ; / 1024: the cosine, in 1024ths
        add  eax, 1024          ; 0..2048
        imul eax, 7             ; 0..14336
        add  eax, 1024          ; + half of 2048: rounded
        sar  eax, 11            ; / 2048: 0..7
        jns  .lo
        xor  eax, eax           ; (a normal longer than a unit could go past)
.lo:    cmp  eax, 7
        jbe  .out
        mov  eax, 7
.out:   ret

;  A fault in the file: "line N: why", and back to DOS. DX = the why.
Fail:   push dx
        mov  dx, TLine
        call Puts
        movzx eax, word [LineNo]
        xor  cx, cx
        call PutNum
        pop  dx
        call Puts
        mov  ax, 4C01h          ; back to DOS, exit code 1
        int  21h

;  Does the line at SI begin with the word at DI (ended by 0)? ZF = 1 if
;  so, and SI is past it; ZF = 0 if not, and SI is where it was.
Is:     push si
.c:     mov  al, [di]
        test al, al             ; the whole word matched?
        jz   .yes
        cmp  al, [si]
        jne  .no                ; ZF = 0: a different letter
        inc  si
        inc  di
        jmp  .c
.yes:   add  sp, 2              ; the old SI is not wanted back
        cmp  al, al             ; ZF = 1
        ret
.no:    pop  si                 ; POP leaves the flags alone
        ret

;  A name from SI into DI: up to 15 letters, then noughts to its 16th byte,
;  so two names compare as 16 bytes.
GetName:
        mov  cx, NAMELEN-1
.c:     mov  al, [si]
        cmp  al, ' '
        je   .pad
        test al, al
        jz   .pad
        mov  [di], al
        inc  si
        inc  di
        loop .c
.pad:   inc  cx                 ; CX = the bytes left, the last 0 among them
.z:     mov  byte [di], 0
        inc  di
        loop .z
        ret

; ============================================================================
;  THE MTL FILE - names and colours
; ============================================================================
;  In C:
;      while (fgets(line, ...)) {
;          if (line is "newmtl NAME") m = nm++, strcpy(mat[m].name, NAME);
;          else if (line is "Kd r g b")  mat[m].kd = {r, g, b};
;          else skipped++;                       /* Ns Ka Ks Ke Ni d illum */
;      }
ReadMtl:
.line:  call GetLine
        jnc  .look
        ret
.look:  mov  si, Text
        call SkipSp
        mov  di, WNewmtl
        call Is
        je   .new
        mov  di, WKd
        call Is
        je   .kd
        mov  di, WMapKd
        call Is
        je   .map
        inc  word [NSkipM]      ; Ns, Ka, Ks, Ke, Ni, d, illum, #
        jmp  .line

;  map_Kd NAME: this material's colour comes from a picture - its own.
.map:   cmp  word [NMat], 0     ; a map_Kd before any newmtl: nobody's
        je   .line
        call SkipSp
        mov  di, [NMat]
        dec  di                 ; the material being read: the last one
        shl  di, 4              ; * 16: its place in MapNm
        add  di, MapNm
        call GetName            ; the picture's file name, kept
        jmp  .line
.new:   mov  bx, [NMat]
        cmp  bx, MAXM
        jb   .room
        mov  dx, TFullM
        jmp  Fail
.room:  call SkipSp
        mov  di, bx
        shl  di, 4              ; * 16: its place in MatNm
        add  di, MatNm
        call GetName
        movzx ebx, word [NMat]  ; a material with no Kd line: grey
        mov  dword [KdR+ebx*4], 700
        mov  dword [KdG+ebx*4], 700
        mov  dword [KdB+ebx*4], 700
        inc  word [NMat]
        jmp  .line
.kd:    cmp  word [NMat], 0     ; a Kd before any newmtl: nothing to colour
        je   .line
        call Number             ; red
        jc   .bad
        push eax
        call Number             ; green
        jc   .bad2
        push eax
        call Number             ; blue
        jc   .bad3
        movzx ebx, word [NMat]
        dec  ebx                ; the material being read: the last one
        mov  [KdB+ebx*4], eax
        pop  eax
        mov  [KdG+ebx*4], eax
        pop  eax
        mov  [KdR+ebx*4], eax
        jmp  .line
.bad3:  pop  eax
.bad2:  pop  eax
.bad:   mov  dx, TBadKd
        jmp  Fail

;  Each usemtl name matched with a material, by its sixteen bytes. In C:
;      for (u = 0; u < nuse; u++)
;          for (usemat[u] = NONE, m = 0; m < nm; m++)
;              if (!memcmp(usenm[u], matnm[m], 16)) usemat[u] = m;
Pair:   xor  bx, bx             ; BX = a usemtl name
.u:     cmp  bx, [NUse]
        jae  .out
        mov  byte [UseMat+bx], 0FFh     ; none yet
        xor  dx, dx             ; DX = a material
.m:     cmp  dx, [NMat]
        jae  .next
        mov  si, bx
        shl  si, 4
        add  si, UseNm          ; DS:SI = the OBJ's name
        mov  di, dx
        shl  di, 4
        add  di, MatNm          ; ES:DI = the MTL's
        mov  cx, NAMELEN
        repe cmpsb              ; byte for byte, while they agree
        jne  .nm
        mov  [UseMat+bx], dl    ; the same: name BX is material DX
        jmp  .next
.nm:    inc  dx
        jmp  .m
.next:  inc  bx
        jmp  .u
.out:   ret

; ============================================================================
;  THE LIGHT IN THE DAC - every colour in eight shades
; ============================================================================
;  Colour c is eight DAC registers, c * 8 + k: k = 0 the darkest, k = 7 the
;  colour itself. A face's light k picks one of them; nothing is worked
;  out at the pixel but an addition.
;  In C:   dac[c*8 + k] = colour * (20 + 6*k) / 62;      /* k = 0..7 */
;  In: AL = c; BL, BH, CL = its red, green and blue, 0..63.
Ramp:   push ax
        shl  al, 3              ; c * 8: its first register
        mov  dx, 3C8h
        out  dx, al
        inc  dx                 ; DX = 3C9h: it moves on by itself
        xor  ch, ch             ; CH = k
.k:     mov  al, bl
        call .one
        out  dx, al             ; red
        mov  al, bh
        call .one
        out  dx, al             ; green
        mov  al, cl
        call .one
        out  dx, al             ; blue
        inc  ch
        cmp  ch, SHADES
        jb   .k
        pop  ax
        ret
.one:   push cx
        push dx
        movzx ax, al            ; AX = the colour, 0..63
        movzx cx, ch
        imul cx, 6              ; 6k...
        add  cx, 20             ; CX = 20 + 6k: 20..62
        imul ax, cx             ; colour * (20 + 6k): 3906 at most
        xor  dx, dx
        mov  cx, 62
        div  cx                 ; / 62: AL = the shade
        pop  dx
        pop  cx
        ret

;  Every colour's eight shades: the pictures' sixteen from the first
;  picture's palette, then the materials' Kd: 16 + 15 colours, 248
;  registers, and the last eight are the sky, the land and the words.
Shades: xor  al, al             ; AL = a picture colour
        mov  si, Pal
.p:     cmp  al, byte [PalN]
        jae  .mats
        mov  bl, [si+2]         ; red - the BMP keeps blue, green, red
        shr  bl, 2              ; 0..255 -> the DAC's 0..63
        mov  bh, [si+1]         ; green
        shr  bh, 2
        mov  cl, [si]           ; blue
        shr  cl, 2
        call Ramp
        add  si, 4
        inc  al
        jmp  .p
.mats:  xor  ebx, ebx           ; EBX = a material
.m:     cmp  bx, [NMat]
        jae  .out
        mov  eax, [KdR+ebx*4]
        call Six
        mov  [R6], al
        mov  eax, [KdG+ebx*4]
        call Six
        mov  [G6], al
        mov  eax, [KdB+ebx*4]
        call Six
        mov  cl, al             ; CL = blue
        mov  al, bl
        add  al, PICCOLS        ; material m is colour 16 + m
        push bx
        mov  bl, [R6]
        mov  bh, [G6]
        call Ramp
        pop  bx
        inc  ebx
        jmp  .m
.out:   ret
;  In C:   dac = (kd * 63 + 512) / 1024;   kd in 1024ths, dac 0..63
Six:    imul eax, 63            ; 0..1024 -> 0..64512
        add  eax, 512           ; rounded
        sar  eax, 10            ; / 1024: 0..63
        jns  .lo
        xor  eax, eax           ; a Kd below nought: black
.lo:    cmp  eax, 63
        jbe  .hi
        mov  eax, 63            ; above one: as bright as the DAC goes
.hi:    ret

; ============================================================================
;  THE PICTURES - a BMP to a material, read with DOS as it lies
; ============================================================================
;  Each material with a map_Kd gets its picture; the pictures lie side by
;  side above 64K, 4096 bytes each. Out: NPic, and MatPic[m] = the
;  material's picture from one, 0 for none.
LoadPics:
        xor  bx, bx             ; BX = a material
.m:     cmp  bx, [NMat]
        jae  .out
        mov  si, bx
        shl  si, 4
        add  si, MapNm          ; SI = its map_Kd's file name
        cmp  byte [si], 0       ; none?
        je   .next
        cmp  word [NPic], MAXPIC        ; room for one more?
        jb   .room
        mov  dx, TManyP
        call Puts
        call .name
        mov  dx, CrLf
        call Puts
        jmp  .warn
.room:  push bx
        push si
        call LoadBmp            ; CF = 1 and AL = why, if it failed
        pop  si
        pop  bx
        jc   .fail
        inc  word [NPic]
        mov  al, byte [NPic]
        mov  [MatPic+bx], al    ; material BX: picture NPic
        jmp  .next
.fail:  cmp  al, 1
        jne  .notours
        mov  dx, TNoBmp         ; not there: its name, said
        call Puts
        call .name
        mov  dx, CrLf
        call Puts
        jmp  .warn
.notours:
        call .name              ; there, but not a picture this reader takes
        mov  dx, TBadBmp
        call Puts
.warn:  mov  byte [Warned], 1
.next:  inc  bx
        jmp  .m
.out:   ret
.name:  push si                 ; the name at SI, on the screen
.nc:    lodsb
        test al, al
        jz   .nd
        mov  dl, al
        push si
        call PutChr
        pop  si
        jmp  .nc
.nd:    pop  si
        ret

;  One BMP, the file named at SI: its pixels to picture number NPic. The
;  file, by offset:
;      00h  'BM'                        0Ah  dd where the pixels start
;      12h  dd the width                16h  dd the height: above nought,
;      1Ch  dw bits a pixel                     the bottom row comes first
;      1Eh  dd compression: 0, none     2Eh  dd colours used: 0 means 256
;      36h  the palette, 4 bytes a colour: blue, green, red, nought
;  This reader takes 64 x 64 only, so a texel's row is v's last six bits *
;  64, and all of them are one size in memory. DOS reads into our 64K -
;  DS:DX is a 16-bit address - so the pixels come into PicBuf and a REP
;  MOVSD carries them up to their place. Out: CF = 1 and AL = 1 not
;  there, 2 not ours.
LoadBmp:
        mov  ax, 3D00h          ; DOS: open, to read
        mov  dx, si
        int  21h                ; AX = the handle
        jnc  .open
        mov  al, 1              ; why: not there
        stc
        ret
.open:  mov  [Fh], ax
        mov  ah, 3Fh            ; DOS: read the two headers, 54 bytes
        mov  bx, [Fh]
        mov  cx, 54
        mov  dx, Hdr
        int  21h
        jc   .bad
        cmp  ax, 54
        jne  .bad
        cmp  word [Hdr], 'BM'   ; a BMP at all?
        jne  .bad
        cmp  word [Hdr+1Ch], 8  ; a byte a pixel?
        jne  .bad
        cmp  dword [Hdr+1Eh], 0 ; not compressed?
        jne  .bad
        cmp  dword [Hdr+12h], PICSZ     ; 64 across...
        jne  .bad
        cmp  dword [Hdr+16h], PICSZ     ; ...and 64 up, bottom row first
        jne  .bad
        mov  eax, dword [Hdr+2Eh]       ; the colours it uses...
        test eax, eax
        jnz  .n
        mov  eax, 256           ; ...0: all 256
.n:     cmp  eax, PICCOLS       ; sixteen at most
        ja   .bad
        cmp  word [NPic], 0     ; the first picture: its palette is the town's
        jne  .pix
        mov  [PalN], ax
        shl  ax, 2              ; four bytes a colour
        mov  cx, ax
        mov  ah, 3Fh            ; DOS: read the palette, right after
        mov  bx, [Fh]
        mov  dx, Pal
        int  21h
        jc   .bad
.pix:   mov  ax, 4200h          ; DOS: go to an offset from the start...
        mov  bx, [Fh]
        mov  dx, word [Hdr+0Ah] ; ...CX:DX = where the pixels start
        mov  cx, word [Hdr+0Ch]
        int  21h
        jc   .bad
        mov  ah, 3Fh            ; DOS: all 4096 of them, into PicBuf
        mov  bx, [Fh]
        mov  cx, PICSZ*PICSZ
        mov  dx, PicBuf
        int  21h
        jc   .bad
        cmp  ax, PICSZ*PICSZ    ; all there?
        jne  .bad
        mov  ah, 3Eh            ; DOS: close it
        mov  bx, [Fh]
        int  21h
        movzx edi, word [NPic]
        shl  edi, 12            ; * 4096: its place among the pictures
        add  edi, Pics          ; ES:EDI = up there
        mov  esi, PicBuf        ; DS:ESI = down here
        mov  ecx, PICSZ*PICSZ/4
        rep  movs dword [edi], [esi]
        clc
        ret
.bad:   mov  ah, 3Eh
        mov  bx, [Fh]
        int  21h
        mov  al, 2              ; why: not a picture this reader takes
        stc
        ret

;  Is triangle ESI drawn with a picture? CF = 1 if its material has one and
;  all three corners a vt; then TexNow = where that picture is.
Textured:
        movzx ebx, byte [TM+esi]        ; its usemtl name
        cmp  bl, 0FFh
        je   .no
        mov  bl, [UseMat+bx]            ; its material
        cmp  bl, 0FFh
        je   .no
        movzx eax, byte [MatPic+bx]     ; its picture, from one
        test eax, eax
        jz   .no
        cmp  word [UA+esi*2], NOVT
        je   .no
        cmp  word [UB+esi*2], NOVT
        je   .no
        cmp  word [UC+esi*2], NOVT
        je   .no
        dec  eax
        shl  eax, 12            ; * 4096
        add  eax, Pics
        mov  [TexNow], eax      ; DS:TexNow = the picture's first texel
        stc
        ret
.no:    clc
        ret

;  Triangle ESI's three picture points into TU0..TV2, in texels * 65536:
;  u * 64 across, v * 64 up. Past 1 they stay as they are: the span keeps
;  the texel's last six bits, and the picture comes round again.
;  In C:   tu = vt.u * 64 * 65536;   tv = vt.v * 64 * 65536;
CornersT:
        movzx ebx, word [UA+esi*2]
        call .uv
        mov  [TU0], eax
        mov  [TV0], edx
        movzx ebx, word [UB+esi*2]
        call .uv
        mov  [TU1], eax
        mov  [TV1], edx
        movzx ebx, word [UC+esi*2]
        call .uv
        mov  [TU2], eax
        mov  [TV2], edx
        ret
.uv:    mov  eax, [VU+ebx*4]    ; u, in 1024ths...
        shl  eax, 12            ; ...* 64 * 65536 / 1024
        mov  edx, [VV+ebx*4]    ; v the same
        shl  edx, 12
        ret

;  The DAC register a flat triangle ESI is filled with: its material's
;  colour, 16 + m, in the triangle's light; plain grey if it has none.
;  In C:   ink = (16 + material) * 8 + light;
Colour: mov  al, C_GREY
        movzx ebx, byte [TM+esi]        ; its usemtl name
        cmp  bl, 0FFh                   ; none: before any usemtl
        je   .out
        mov  bl, [UseMat+bx]            ; the name's material
        cmp  bl, 0FFh                   ; none: not in the MTL
        je   .out
        mov  al, bl
        add  al, PICCOLS
        shl  al, 3              ; * 8: the colour's darkest shade...
        or   al, [TL+esi]       ; ...and up by the face's light
.out:   ret

; ============================================================================
;  THE TABLES, PRINTED - what the reader understood
; ============================================================================
List:   mov  ax, 3              ; a clean text screen
        int  10h
        mov  dx, FNameD         ; the file's name...
        call Puts
        mov  dx, THead
        call Puts
        movzx eax, word [ObjLines]
        xor  cx, cx
        call PutNum
        mov  dx, TLines
        call Puts
        movzx eax, word [NV]
        xor  cx, cx
        call PutNum
        mov  dx, TCnV
        call Puts
        movzx eax, word [NVT]
        xor  cx, cx
        call PutNum
        mov  dx, TCnT
        call Puts
        movzx eax, word [NVN]
        xor  cx, cx
        call PutNum
        mov  dx, TCnN
        call Puts
        movzx eax, word [NFace]
        xor  cx, cx
        call PutNum
        mov  dx, TCnF
        call Puts
        movzx eax, word [NT]
        xor  cx, cx
        call PutNum
        mov  dx, TTris
        call Puts
        movzx eax, word [NSkip]
        xor  cx, cx
        call PutNum
        mov  dx, TSkip
        call Puts

        mov  dx, 0300h          ; row 3, column 0
        call Cursor
        mov  dx, TColV
        call Puts
        mov  dx, 0328h          ; row 3, column 40
        call Cursor
        mov  dx, TColF
        call Puts

        xor  si, si             ; SI = a corner
.vrow:  cmp  si, [NV]
        jae  .mats
        cmp  si, 8              ; eight rows fit, above the materials
        jae  .vmore
        mov  dx, si
        mov  dh, dl
        add  dh, 4              ; DH = 4 + the corner: its row
        xor  dl, dl
        call Cursor
        push si
        movzx eax, si
        inc  eax                ; numbered from ONE, as the f lines count
        mov  cx, 4
        call PutNum
        pop  si
        push si
        movzx ebx, si
        mov  eax, [VX+ebx*4]
        call PutFix2
        pop  si
        push si
        movzx ebx, si
        mov  eax, [VY+ebx*4]
        call PutFix
        pop  si
        push si
        movzx ebx, si
        mov  eax, [VZ+ebx*4]
        call PutFix
        pop  si
        inc  si
        jmp  .vrow
.vmore: mov  dx, 0C00h          ; row 12
        call Cursor
        mov  dx, TMore
        call Puts

.mats:  mov  dx, 0D00h          ; row 13: the materials, and their pictures
        call Cursor
        mov  dx, TColM
        call Puts
        xor  bx, bx             ; BX = a material
.mrow:  cmp  bx, [NMat]
        jae  .faces
        cmp  bx, 9              ; nine rows fit
        jae  .faces
        push bx
        mov  dh, bl
        add  dh, 14             ; DH = its row
        mov  dl, 1
        call Cursor
        pop  bx
        push bx
        mov  si, bx
        shl  si, 4
        add  si, MatNm          ; its name...
        mov  cx, 17
        call PutName
        pop  bx
        push bx
        cmp  byte [MatPic+bx], 0
        je   .kd
        mov  si, bx
        shl  si, 4
        add  si, MapNm          ; ...and its picture
        mov  cx, 14
        call PutName
        jmp  .mnext
.kd:    mov  dx, TKdOwn         ; ...or none: its Kd
        call Puts
.mnext: pop  bx
        inc  bx
        jmp  .mrow

.faces: xor  si, si             ; SI = a triangle
.frow:  cmp  si, [NT]
        jae  .key
        cmp  si, 18
        jae  .fmore
        mov  dx, si
        mov  dh, dl
        add  dh, 4
        mov  dl, 40
        call Cursor
        push si
        movzx eax, si
        inc  eax
        mov  cx, 4
        call PutNum
        mov  dl, ' '
        call PutChr
        pop  si
        movzx ebx, si
        push si
        push ebx
        mov  ax, [TA+ebx*2]     ; the first corner, v/vt/vn
        mov  dx, [UA+ebx*2]
        call PutCorner
        pop  ebx
        push ebx
        mov  ax, [TB+ebx*2]
        mov  dx, [UB+ebx*2]
        call PutCorner
        pop  ebx
        mov  ax, [TC+ebx*2]
        mov  dx, [UC+ebx*2]
        call PutCorner
        pop  si
        movzx ebx, si
        mov  dl, [TL+ebx]       ; and the light its normal gave it
        add  dl, '0'
        call PutChr
        inc  si
        jmp  .frow
.fmore: mov  dx, 1628h          ; row 22, column 40
        call Cursor
        mov  dx, TMore
        call Puts
.key:   mov  dx, 1800h          ; the last row
        call Cursor
        mov  dx, TKey
        call Puts
        ret
;  A triangle's corner: AX = v, DX = vt (NOVT: none), both from nought.
;  The reader keeps a triangle's light, not its normals, so the row ends
;  with the light. "598/255   " - in 10 columns.
PutCorner:
        push dx
        movzx eax, ax
        inc  eax                ; back to the file's numbering: from one
        mov  di, NumTxt
        call NumStr             ; "598"
        pop  dx
        cmp  dx, NOVT           ; no picture point: the v alone
        je   .nt
        mov  byte [di], '/'
        inc  di
        movzx eax, dx
        inc  eax
        call NumStr             ; "598/255"
.nt:    mov  byte [di], '$'
        mov  cx, di
        sub  cx, NumTxt         ; CX = its length
        neg  cx
        add  cx, 10             ; CX = spaces after it...
        jns  .fits
        xor  cx, cx             ; ...none, if it is longer
.fits:  push cx
        mov  dx, NumTxt
        call Puts
        pop  cx
        jcxz .out
.sp:    push cx
        mov  dl, ' '
        call PutChr
        pop  cx
        loop .sp
.out:   ret

;  The text at SI, ended by 0, onto DI; DI is left on its 0.
Append: lodsb
        stosb
        test al, al
        jnz  Append
        dec  di
        ret

;  A name at SI, up to its 0 or CX letters, padded with spaces to CX.
PutName:
.c:     mov  dl, [si]
        test dl, dl
        jz   .pad
        push cx
        call PutChr
        pop  cx
        inc  si
        loop .c
        ret
.pad:   push cx
        mov  dl, ' '
        call PutChr
        pop  cx
        loop .pad
        ret

PutFix2:                   ; two spaces, then the number
        push eax
        mov  dl, ' '
        call PutChr
        mov  dl, ' '
        call PutChr
        pop  eax
        jmp  PutFix

; ---- lesson 29's gate, and the beam ------------------------------------------------
;  The 21st address wire: BL = FFh if the gate is SHUT.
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

;  Bit 3 of 3DAh is 1 while the beam goes back to the top.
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
;  DRAWING INTO THE BACK BUFFER - above 1 MB, through DS and ES
; ============================================================================
;  [BufOff] is the buffer's address less our start: DS:EDI = BufOff + y*640
;  + x is the pixel (x, y). Nothing reaches the screen until Blit.

;  The picture before the town: the sky down to the horizon, the land
;  below it - the flight simulators' oldest trick, a world out to the
;  horizon for two colours - and every depth nought: "nothing drawn here
;  yet, as far as can be". A row at a time, REP STOSD; then the depths,
;  153600 double words - two bytes a pixel.
;  In C:   for (y = 0; y < 480; y++)
;              memset(row y, y < hor/2 ? SKY : y < hor ? BG : FIELD, 640);
Clear:  mov  edi, [BufOff]
        xor  edx, edx           ; EDX = a row
.row:   mov  eax, C_FIELD*01010101h     ; below the horizon: the land
        cmp  edx, [Hor]
        jge  .fill
        mov  eax, C_BG*01010101h        ; above it: the pale sky...
        mov  ebx, [Hor]
        sar  ebx, 1
        cmp  edx, ebx
        jge  .fill
        mov  eax, C_SKY*01010101h       ; ...and the deep sky higher up
.fill:  mov  ecx, SCRW/4        ; ECX = 160 double words: a row
        rep  stos dword [edi]
        inc  edx
        cmp  edx, SCRH
        jb   .row
        mov  edi, [ZOff]        ; the depths, right after the picture
        mov  ecx, SCRW*SCRH*2/4 ; ECX = 153600 double words
        xor  eax, eax           ; w = 0: further than anything
        rep  stos dword [edi]
        ret

;  Lesson 2B's copy: the buffer into the card, a line at a time, by the pitch.
Blit:   mov  edi, [LfbOff]      ; ES:EDI = the card's memory
        mov  esi, [BufOff]      ; DS:ESI = the buffer
        mov  edx, SCRH          ; EDX = lines to go
.line:  push edi
        mov  ecx, SCRW/4        ; ECX = 160 double words: a line
        rep  movs dword [edi], [esi]
        pop  edi
        add  edi, [Pitch]       ; the card's next line: a PITCH further
        dec  edx
        jnz  .line
        ret

;  In C:   if (x < 640 && y < 480) buf[y*640 + x] = ink;   ECX = x, EDX = y
Plot:   cmp  ecx, SCRW          ; unsigned: a negative x is huge, and fails
        jae  .out
        cmp  edx, SCRH
        jae  .out
        imul edi, edx, SCRW     ; EDI = y * 640
        add  edi, ecx           ; + x
        add  edi, [BufOff]      ; DS:EDI = the pixel
        mov  al, [Ink]
        mov  [edi], al
.out:   ret

;  A line from (LX0, LY0) to (LX1, LY1): Bresenham's, in all eight
;  directions. ERR says which way the true line is from the last pixel.
;  In C:
;      dx = abs(x1-x0); sx = x0<x1 ? 1 : -1;
;      dy = -abs(y1-y0); sy = y0<y1 ? 1 : -1;  err = dx + dy;
;      for (;;) { plot(x0, y0); if (x0 == x1 && y0 == y1) break;
;                 e2 = 2*err;
;                 if (e2 >= dy) { err += dy; x0 += sx; }
;                 if (e2 <= dx) { err += dx; y0 += sy; } }
Line:   pushad
        mov  eax, [LX1]
        sub  eax, [LX0]         ; EAX = x1 - x0
        mov  ebx, 1             ; EBX = sx: to the right...
        jns  .px
        neg  eax                ; EAX = |x1 - x0|
        neg  ebx                ; ...or to the left
.px:    mov  [DXa], eax
        mov  [SXs], ebx
        mov  eax, [LY1]
        sub  eax, [LY0]         ; EAX = y1 - y0
        mov  ebx, 1             ; EBX = sy: down...
        jns  .py
        neg  eax
        neg  ebx                ; ...or up
.py:    neg  eax                ; EAX = -|y1 - y0|
        mov  [DYa], eax
        mov  [SYs], ebx
        mov  ebp, [DXa]
        add  ebp, [DYa]         ; EBP = err = dx + dy
        mov  ecx, [LX0]         ; ECX, EDX = the pen
        mov  edx, [LY0]
.pt:    call Plot
        cmp  ecx, [LX1]
        jne  .on
        cmp  edx, [LY1]
        je   .out               ; at the end
.on:    lea  eax, [ebp+ebp]     ; EAX = e2 = 2 * err
        cmp  eax, [DYa]
        jl   .noy
        add  ebp, [DYa]         ; err += dy
        add  ecx, [SXs]         ; a step across
.noy:   cmp  eax, [DXa]
        jg   .pt
        add  ebp, [DXa]         ; err += dx
        add  edx, [SYs]         ; a step down or up
        jmp  .pt
.out:   popad
        ret

; ============================================================================
;  A TRIANGLE, FILLED - a row at a time, a pixel at a time, by its depth
; ============================================================================
;  In: (TX, TY) on the screen and TW, how near, for each corner; [Ink].
;
;  Lesson 2C's rows; and down each edge, besides x, a second number: w,
;  the corner's NEARNESS, 65000 * near / d - big close to the eye, small
;  far away. Along a row it moves evenly, as u and v do. At each pixel the
;  depth picture keeps the w of the nearest face drawn THERE so far: if
;  this face is nearer, it takes the pixel and leaves its own w; if not,
;  the pixel is left alone, whatever order the faces come in. It is 1/d,
;  not d, that moves evenly across the screen - so w is right at every
;  pixel, not only at the corners.
;  In C:
;      for each row y, as before:  left = (x, w), right = (x, w);
;          dw = (right.w - left.w) / (right.x - left.x);
;          for (x = left.x; x <= right.x; x++, w += dw)
;              if (w > depth[y][x]) { depth[y][x] = w; buf[y][x] = ink; }
Tri:    pushad
        mov  eax, [TY0]         ; three compares sort three corners
        cmp  eax, [TY1]
        jle  .s1
        call .swap01
.s1:    mov  eax, [TY1]
        cmp  eax, [TY2]
        jle  .s2
        call .swap12
.s2:    mov  eax, [TY0]
        cmp  eax, [TY1]
        jle  .s3
        call .swap01
.s3:    mov  ecx, [TY2]
        sub  ecx, [TY0]         ; ECX = the height
        jz   .out               ; no rows at all
        mov  eax, [TX2]         ; the long edge: x's slope in 16.16...
        sub  eax, [TX0]
        shl  eax, 16
        call .div
        mov  [S02], eax
        mov  eax, [TW2]         ; ...and w's
        sub  eax, [TW0]
        call .div
        mov  [SW02], eax
        mov  ecx, [TY1]
        sub  ecx, [TY0]         ; the upper short edge's
        jz   .z01
        mov  eax, [TX1]
        sub  eax, [TX0]
        shl  eax, 16
        call .div
        mov  [S01], eax
        mov  eax, [TW1]
        sub  eax, [TW0]
        call .div
        mov  [SW01], eax
.z01:   mov  ecx, [TY2]
        sub  ecx, [TY1]         ; the lower short edge's
        jz   .z12
        mov  eax, [TX2]
        sub  eax, [TX1]
        shl  eax, 16
        call .div
        mov  [S12], eax
        mov  eax, [TW2]
        sub  eax, [TW1]
        call .div
        mov  [SW12], eax
.z12:   mov  edx, [TY0]         ; EDX = y, from the top...
        test edx, edx
        jns  .rows
        xor  edx, edx           ; ...but not above the screen
.rows:  cmp  edx, [TY2]         ; past the bottom corner?
        jge  .out
        cmp  edx, SCRH          ; past the screen's bottom?
        jge  .out
        mov  [RowY], edx
        mov  ecx, edx
        sub  ecx, [TY0]         ; ECX = y - y0: down the long edge
        mov  eax, ecx
        imul eax, [S02]
        mov  ebx, [TX0]
        shl  ebx, 16
        add  eax, ebx
        mov  [XA], eax          ; its x...
        mov  eax, ecx
        imul eax, [SW02]
        add  eax, [TW0]
        mov  [WA0], eax         ; ...and its w
        cmp  edx, [TY1]         ; above the middle corner: the upper edge
        jge  .low
        mov  eax, ecx
        imul eax, [S01]
        mov  ebx, [TX0]
        shl  ebx, 16
        add  eax, ebx
        mov  [XB], eax
        mov  eax, ecx
        imul eax, [SW01]
        add  eax, [TW0]
        mov  [WB0], eax
        jmp  .span
.low:   mov  ecx, edx
        sub  ecx, [TY1]         ; ECX = y - y1: down the lower edge
        mov  eax, ecx
        imul eax, [S12]
        mov  ebx, [TX1]
        shl  ebx, 16
        add  eax, ebx
        mov  [XB], eax
        mov  eax, ecx
        imul eax, [SW12]
        add  eax, [TW1]
        mov  [WB0], eax
.span:  mov  eax, [XA]          ; A on the left, B on the right
        cmp  eax, [XB]
        jle  .lr
        xchg eax, [XB]
        mov  [XA], eax
        mov  eax, [WA0]
        xchg eax, [WB0]
        mov  [WA0], eax
.lr:    mov  eax, [XA]
        add  eax, 8000h
        sar  eax, 16            ; EAX = the left pixel
        mov  ebx, [XB]
        add  ebx, 8000h
        sar  ebx, 16            ; EBX = the right pixel
        mov  ecx, ebx
        sub  ecx, eax           ; ECX = the row's width less one
        jle  .flat              ; one pixel, or none: no step to take
        mov  esi, eax
        mov  eax, [WB0]
        sub  eax, [WA0]
        cdq
        idiv ecx                ; dw: w's step from one pixel to the next
        mov  [StepW], eax
        mov  eax, esi
        jmp  .clip
.flat:  mov  dword [StepW], 0
.clip:  mov  ecx, [WA0]         ; ECX = w at the left end
        test eax, eax           ; off the screen's left side?
        jns  .r
        neg  eax                ; EAX = the pixels cut off
        imul eax, [StepW]
        add  ecx, eax           ; w moved on past them
        xor  eax, eax           ; the row starts at the screen's edge
.r:     cmp  ebx, SCRW-1
        jle  .r0
        mov  ebx, SCRW-1
.r0:    mov  ebp, ebx
        sub  ebp, eax           ; EBP = the pixels less one
        jl   .next
        inc  ebp                ; EBP = the pixels to draw
        imul edi, [RowY], SCRW
        add  edi, eax
        add  edi, [BufOff]      ; DS:EDI = the row's first pixel
        mov  dl, [Ink]          ; DL = the colour
.px:    lea  ebx, [edi*2]
        add  ebx, [ZDelta]      ; DS:EBX = this pixel's depth
        mov  eax, ecx
        shr  eax, 8             ; AX = w, whole
        cmp  ax, [ebx]          ; nearer than the face there now?
        jbe  .hid               ;  no: that one stays
        mov  [ebx], ax          ; yes: this face's depth...
        mov  [edi], dl          ; ...and its colour
.hid:   inc  edi
        add  ecx, [StepW]       ; w on, a pixel's worth
        dec  ebp
        jnz  .px
.next:  mov  edx, [RowY]
        inc  edx
        jmp  .rows
.out:   popad
        ret
;  EAX / ECX, signed: a slope.
.div:   cdq
        idiv ecx
        ret
.swap01:
        mov  eax, [TX0]
        xchg eax, [TX1]
        mov  [TX0], eax
        mov  eax, [TY0]
        xchg eax, [TY1]
        mov  [TY0], eax
        mov  eax, [TW0]
        xchg eax, [TW1]
        mov  [TW0], eax
        ret
.swap12:
        mov  eax, [TX1]
        xchg eax, [TX2]
        mov  [TX1], eax
        mov  eax, [TY1]
        xchg eax, [TY2]
        mov  [TY1], eax
        mov  eax, [TW1]
        xchg eax, [TW2]
        mov  [TW1], eax
        ret

; ============================================================================
;  A TRIANGLE WITH A PICTURE ON IT - affine, by its depth, in its light
; ============================================================================
;  In: (TX, TY), TW and (TU, TV) for each corner, TU and TV in texels *
;  65536; [TexNow] the picture, [Lev] the face's light.
;
;  Lesson 2C's TexTri, with Tri's w carried beside u and v. The picture is
;  64 x 64: a texel's row is v's whole part AND 63, times 64 - six bits
;  each, so u = 10.3 is the picture's 0.3 again, ten pictures on. The
;  texel is a colour 0..15; times 8, and the face's light added, it is the
;  DAC register of that colour in that light.
;  In C:
;      for each row y, as Tri:   left = (x, u, v, w), right = (x, u, v, w);
;          for (x = left.x; x <= right.x; x++, u += du, v += dv, w += dw)
;              if (w > depth[y][x]) {
;                  depth[y][x] = w;
;                  texel = pic[(v >> 16) & 63][(u >> 16) & 63];
;                  buf[y][x] = texel * 8 + light;
;              }
TexTri: pushad
        mov  eax, [TY0]         ; sorted top to bottom, as Tri does -
        cmp  eax, [TY1]         ;  each corner's u, v and w going with it
        jle  .s1
        call .swap01
.s1:    mov  eax, [TY1]
        cmp  eax, [TY2]
        jle  .s2
        call .swap12
.s2:    mov  eax, [TY0]
        cmp  eax, [TY1]
        jle  .s3
        call .swap01
.s3:    mov  ecx, [TY2]
        sub  ecx, [TY0]         ; ECX = the height
        jz   .out
        mov  eax, [TX2]         ; the long edge's four slopes
        sub  eax, [TX0]
        shl  eax, 16
        call .div
        mov  [SX02], eax
        mov  eax, [TU2]
        sub  eax, [TU0]
        call .div
        mov  [SU02], eax
        mov  eax, [TV2]
        sub  eax, [TV0]
        call .div
        mov  [SV02], eax
        mov  eax, [TW2]
        sub  eax, [TW0]
        call .div
        mov  [SW02], eax
        mov  ecx, [TY1]
        sub  ecx, [TY0]         ; the upper short edge's
        jz   .z01
        mov  eax, [TX1]
        sub  eax, [TX0]
        shl  eax, 16
        call .div
        mov  [SX01], eax
        mov  eax, [TU1]
        sub  eax, [TU0]
        call .div
        mov  [SU01], eax
        mov  eax, [TV1]
        sub  eax, [TV0]
        call .div
        mov  [SV01], eax
        mov  eax, [TW1]
        sub  eax, [TW0]
        call .div
        mov  [SW01], eax
.z01:   mov  ecx, [TY2]
        sub  ecx, [TY1]         ; the lower short edge's
        jz   .z12
        mov  eax, [TX2]
        sub  eax, [TX1]
        shl  eax, 16
        call .div
        mov  [SX12], eax
        mov  eax, [TU2]
        sub  eax, [TU1]
        call .div
        mov  [SU12], eax
        mov  eax, [TV2]
        sub  eax, [TV1]
        call .div
        mov  [SV12], eax
        mov  eax, [TW2]
        sub  eax, [TW1]
        call .div
        mov  [SW12], eax
.z12:   mov  edx, [TY0]         ; EDX = y, from the top, not above the screen
        test edx, edx
        jns  .rows
        xor  edx, edx
.rows:  cmp  edx, [TY2]
        jge  .out
        cmp  edx, SCRH
        jge  .out
        mov  [RowY], edx
        mov  ecx, edx
        sub  ecx, [TY0]         ; ECX = y - y0: down the long edge
        mov  eax, ecx
        imul eax, [SX02]
        mov  ebx, [TX0]
        shl  ebx, 16
        add  eax, ebx
        mov  [XA], eax          ; its x...
        mov  eax, ecx
        imul eax, [SU02]
        add  eax, [TU0]
        mov  [UA0], eax         ; ...its u...
        mov  eax, ecx
        imul eax, [SV02]
        add  eax, [TV0]
        mov  [VA0], eax         ; ...its v...
        mov  eax, ecx
        imul eax, [SW02]
        add  eax, [TW0]
        mov  [WA0], eax         ; ...its w
        cmp  edx, [TY1]         ; above the middle corner: the upper edge
        jge  .low
        mov  eax, ecx
        imul eax, [SX01]
        mov  ebx, [TX0]
        shl  ebx, 16
        add  eax, ebx
        mov  [XB], eax
        mov  eax, ecx
        imul eax, [SU01]
        add  eax, [TU0]
        mov  [UB0], eax
        mov  eax, ecx
        imul eax, [SV01]
        add  eax, [TV0]
        mov  [VB0], eax
        mov  eax, ecx
        imul eax, [SW01]
        add  eax, [TW0]
        mov  [WB0], eax
        jmp  .span
.low:   mov  ecx, edx
        sub  ecx, [TY1]         ; ECX = y - y1: down the lower edge
        mov  eax, ecx
        imul eax, [SX12]
        mov  ebx, [TX1]
        shl  ebx, 16
        add  eax, ebx
        mov  [XB], eax
        mov  eax, ecx
        imul eax, [SU12]
        add  eax, [TU1]
        mov  [UB0], eax
        mov  eax, ecx
        imul eax, [SV12]
        add  eax, [TV1]
        mov  [VB0], eax
        mov  eax, ecx
        imul eax, [SW12]
        add  eax, [TW1]
        mov  [WB0], eax
.span:  mov  eax, [XA]          ; A on the left, B on the right
        cmp  eax, [XB]
        jle  .lr
        xchg eax, [XB]
        mov  [XA], eax
        mov  eax, [UA0]
        xchg eax, [UB0]
        mov  [UA0], eax
        mov  eax, [VA0]
        xchg eax, [VB0]
        mov  [VA0], eax
        mov  eax, [WA0]
        xchg eax, [WB0]
        mov  [WA0], eax
.lr:    mov  eax, [XA]
        add  eax, 8000h
        sar  eax, 16            ; EAX = the left pixel
        mov  ebx, [XB]
        add  ebx, 8000h
        sar  ebx, 16            ; EBX = the right pixel
        mov  [XL], eax
        mov  ecx, ebx
        sub  ecx, eax           ; ECX = the row's width less one
        jle  .flat              ; one pixel, or none: no steps to take
        mov  eax, [UB0]
        sub  eax, [UA0]
        cdq
        idiv ecx                ; du: u's step from one pixel to the next
        mov  [StepU], eax
        mov  eax, [VB0]
        sub  eax, [VA0]
        cdq
        idiv ecx                ; dv
        mov  [StepV], eax
        mov  eax, [WB0]
        sub  eax, [WA0]
        cdq
        idiv ecx                ; dw
        mov  [StepW], eax
        jmp  .clip
.flat:  xor  eax, eax
        mov  [StepU], eax
        mov  [StepV], eax
        mov  [StepW], eax
.clip:  mov  esi, [UA0]         ; ESI = u, EDX = v, ECX = w at the left end
        mov  edx, [VA0]
        mov  ecx, [WA0]
        mov  eax, [XL]
        test eax, eax           ; off the screen's left side?
        jns  .r
        neg  eax                ; EAX = the pixels cut off
        mov  [Cut], eax
        imul eax, [StepU]
        add  esi, eax           ; u, v and w moved on past them
        mov  eax, [Cut]
        imul eax, [StepV]
        add  edx, eax
        mov  eax, [Cut]
        imul eax, [StepW]
        add  ecx, eax
        xor  eax, eax           ; the row starts at the screen's edge
.r:     cmp  ebx, SCRW-1
        jle  .r0
        mov  ebx, SCRW-1
.r0:    mov  ebp, ebx
        sub  ebp, eax           ; EBP = the pixels less one
        jl   .next
        inc  ebp                ; EBP = the pixels to draw
        imul edi, [RowY], SCRW
        add  edi, eax
        add  edi, [BufOff]      ; DS:EDI = the row's first pixel
.px:    lea  ebx, [edi*2]
        add  ebx, [ZDelta]      ; DS:EBX = this pixel's depth
        mov  eax, ecx
        shr  eax, 8             ; AX = w, whole
        cmp  ax, [ebx]          ; nearer than the face there now?
        jbe  .hid               ;  no: that one stays
        mov  [ebx], ax          ; yes: this face's depth
        mov  ebx, edx
        sar  ebx, 16            ; the texel's row: v's whole part...
        and  ebx, PICSZ-1       ; ...its last six bits...
        shl  ebx, 6             ; ...* 64
        mov  eax, esi
        sar  eax, 16            ; + its column: u's, the same way
        and  eax, PICSZ-1
        add  ebx, eax
        add  ebx, [TexNow]      ; DS:EBX = the texel
        mov  al, [ebx]          ; AL = its colour, 0..15
        shl  al, 3              ; * 8: that colour's darkest shade...
        or   al, [Lev]          ; ...up by the face's light
        mov  [edi], al
.hid:   inc  edi
        add  esi, [StepU]       ; u, v and w on, a pixel's worth
        add  edx, [StepV]
        add  ecx, [StepW]
        dec  ebp
        jnz  .px
.next:  mov  edx, [RowY]
        inc  edx
        jmp  .rows
.out:   popad
        ret
;  EAX / ECX, signed: a slope.
.div:   cdq
        idiv ecx
        ret
.swap01:
        mov  eax, [TX0]
        xchg eax, [TX1]
        mov  [TX0], eax
        mov  eax, [TY0]
        xchg eax, [TY1]
        mov  [TY0], eax
        mov  eax, [TU0]
        xchg eax, [TU1]
        mov  [TU0], eax
        mov  eax, [TV0]
        xchg eax, [TV1]
        mov  [TV0], eax
        mov  eax, [TW0]
        xchg eax, [TW1]
        mov  [TW0], eax
        ret
.swap12:
        mov  eax, [TX1]
        xchg eax, [TX2]
        mov  [TX1], eax
        mov  eax, [TY1]
        xchg eax, [TY2]
        mov  [TY1], eax
        mov  eax, [TU1]
        xchg eax, [TU2]
        mov  [TU1], eax
        mov  eax, [TV1]
        xchg eax, [TV2]
        mov  [TV1], eax
        mov  eax, [TW1]
        xchg eax, [TW2]
        mov  [TW1], eax
        ret

; ============================================================================
;  LETTERS - the BIOS's own 8 x 16 font, into the back buffer
; ============================================================================
;  INT 10h, AX = 1130h, BH = 6 said where the VGA's font is: 16 bytes a
;  letter, a byte a row, the leftmost dot in bit 7.
;  In: SI = the text, ended by 0; ECX = x, EDX = y; AH = the colour
DrawStr:
        mov  fs, [FontSeg]      ; FS = the font's segment
.c:     lodsb                   ; AL = a letter
        test al, al
        jz   .out
        call DrawChr
        add  ecx, 8             ; the next letter, 8 dots on
        jmp  .c
.out:   ret

;  The same, with a dark shadow a dot down and to the right: readable on
;  any face.
DrawStrS:
        push si
        push ecx
        push edx
        push ax
        inc  ecx
        inc  edx
        mov  ah, C_SHADE
        call DrawStr
        pop  ax
        pop  edx
        pop  ecx
        pop  si
        jmp  DrawStr

DrawChr:
        pushad
        cmp  ecx, SCRW-8        ; the whole letter on the screen, or none
        ja   .out               ;  (unsigned: a negative x fails too)
        cmp  edx, SCRH-16
        ja   .out
        movzx bx, al
        shl  bx, 4              ; BX = the letter * 16: its first row
        add  bx, [FontOff]
        imul edi, edx, SCRW
        add  edi, ecx
        add  edi, [BufOff]      ; DS:EDI = the letter's top left
        mov  cl, 16             ; CL = sixteen rows
.row:   mov  al, [fs:bx]        ; AL = this row's eight dots
        inc  bx
        push edi
        mov  ch, 8              ; CH = eight dots
.dot:   shl  al, 1              ; the leftmost dot into CF
        jnc  .no
        mov  [edi], ah          ; a dot of the letter
.no:    inc  edi
        dec  ch
        jnz  .dot
        pop  edi
        add  edi, SCRW          ; the next row down
        dec  cl
        jnz  .row
.out:   popad
        ret

; ============================================================================
;  THE CUBE TURNS - every corner turned, placed and projected
; ============================================================================
;  Lesson 2A's quarter table: sin(0..90 degrees) * 256, 65 words. A circle
;  is 256 steps; the other three quarters are the first one, mirrored.
SINT    dw 0,6,13,19,25,31,38,44,50,56,62,68,74,80,86,92,98,104,109,115
        dw 121,126,132,137,142,147,153,157,162,167,172,177,181,185,190,194
        dw 198,202,206,209,213,216,220,223,226,229,231,234,237,239,241,243
        dw 245,247,248,250,251,252,253,254,255,255,256,256,256

;  In C:   eax = sin(al * 360 / 256) * 256;   E_M3D's SINQ, in 32 bits
Sine:   movzx ebx, al
        mov  cl, bl             ; CL = the angle: bits 6 and 7 are its quarter
        and  ebx, 63            ; EBX = where in the quarter
        test cl, 64             ; the second or the fourth quarter?
        jz   .up
        neg  ebx
        add  ebx, 64            ;  then the table read backwards: 64 - i
.up:    movsx eax, word [SINT+ebx*2]
        test cl, 128            ; the third or the fourth: below the line
        jz   .out
        neg  eax
.out:   ret

;  Two turns: by A round the upright axis - the eye going round the town -
;  and by B round the axis across - how high it looks down from. In C,
;  for each corner:
;      x1 = (x*cosA + z*sinA) / 256;       z1 = (z*cosA - x*sinA) / 256;
;      y2 = (y*cosB - z1*sinB) / 256;      z2 = (y*sinB + z1*cosB) / 256;
;      d  = dist - z2;                     /* how far from the eye */
;      sx = 320 + x1 * 440 / d;            sy = 240 - y2 * 440 / d;
;      w  = 65000 * near / d;              /* how NEAR: 65000 at most */
;  NEAREST is the eye's distance less 1.75 times the town's size: no
;  corner comes nearer, so w never passes 65000, and fits a depth's two
;  bytes.
Turn:   mov  al, byte [AngA+1]
        call Sine
        mov  [SinA], eax
        mov  al, byte [AngA+1]
        add  al, 64             ; cos = the sine a quarter on
        call Sine
        mov  [CosA], eax
        mov  al, byte [AngB+1]
        call Sine
        mov  [SinB], eax
        mov  al, byte [AngB+1]
        add  al, 64
        call Sine
        mov  [CosB], eax
;  The horizon: a point far away along the ground, turned down by B, is
;  on the screen at 240 - 440 * sinB / cosB, however far it is.
        mov  eax, [SinB]
        imul eax, -FOCAL        ; -440 * sinB...
        cdq
        idiv dword [CosB]       ; ...over cosB, never nought below 80 degrees
        add  eax, SCRH/2
        mov  [Hor], eax         ; the row the sky ends on
        xor  esi, esi           ; ESI = a corner
.c:     cmp  si, [NV]
        jae  .out
        mov  eax, [VX+esi*4]
        imul eax, [CosA]        ; x * cosA
        mov  ebx, [VZ+esi*4]
        imul ebx, [SinA]        ; z * sinA
        add  eax, ebx
        sar  eax, 8             ; / 256: EAX = x1
        mov  [X1], eax
        mov  eax, [VZ+esi*4]
        imul eax, [CosA]        ; z * cosA
        mov  ebx, [VX+esi*4]
        imul ebx, [SinA]        ; x * sinA
        sub  eax, ebx
        sar  eax, 8             ; EAX = z1
        mov  [Z1], eax
        mov  eax, [VY+esi*4]
        imul eax, [CosB]        ; y * cosB
        mov  ebx, [Z1]
        imul ebx, [SinB]        ; z1 * sinB
        sub  eax, ebx
        sar  eax, 8             ; EAX = y2
        mov  [Y2], eax
        mov  eax, [VY+esi*4]
        imul eax, [SinB]        ; y * sinB
        mov  ebx, [Z1]
        imul ebx, [CosB]        ; z1 * cosB
        add  eax, ebx
        sar  eax, 8             ; EAX = z2
        mov  ecx, [Dist]
        sub  ecx, eax           ; ECX = d: in front of the eye, always
        mov  eax, [Nearest]
        mov  ebx, WMAX
        mul  ebx                ; EDX:EAX = 65000 * near: 64 bits
        div  ecx                ; / d: EAX = w, 65000 at the most
        shl  eax, 8             ; in 256ths: the edges' slopes keep a fraction
        mov  [VW+esi*4], eax
        mov  eax, [X1]
        imul eax, FOCAL         ; x1 * 440...
        cdq
        idiv ecx                ; ...over the distance
        add  eax, SCRW/2        ; from the screen's middle
        mov  [SX+esi*4], eax
        mov  eax, [Y2]
        imul eax, FOCAL
        cdq
        idiv ecx
        neg  eax                ; the screen's y grows DOWN
        add  eax, SCRH/2
        mov  [SY+esi*4], eax
        inc  esi
        jmp  .c
.out:   ret

; ============================================================================
;  THE FACES - the ones whose front is towards us, in any order
; ============================================================================
;  Lesson 2C's test still throws away the backs - half the work, for one
;  cross product. What it cannot say any more is which face is in FRONT:
;  in a town a face towards us can be behind another. That is the depth's
;  job, at every pixel, so the faces go in the file's order.
;  In C:
;      area = (x1-x0)*(y2-y0) - (x2-x0)*(y1-y0);
;      if (area < 0) fill(t);
Faces:  xor  esi, esi           ; ESI = a triangle
        mov  word [NDrawn], 0
.t:     cmp  si, [NT]
        jae  .out
        mov  byte [Vis+esi], 0
        call Corners            ; TX0..TW2 = its corners on the screen
        mov  eax, [TX1]
        sub  eax, [TX0]
        mov  ebx, [TY2]
        sub  ebx, [TY0]
        imul eax, ebx           ; (x1-x0) * (y2-y0)
        mov  ecx, [TX2]
        sub  ecx, [TX0]
        mov  ebx, [TY1]
        sub  ebx, [TY0]
        imul ecx, ebx           ; (x2-x0) * (y1-y0)
        sub  eax, ecx           ; the area, twice over, with its sign
        jns  .next              ; its back: not drawn
        mov  byte [Vis+esi], 1
        inc  word [NDrawn]
        mov  al, [TL+esi]
        mov  [Lev], al          ; its light
        call Textured           ; with a picture?
        jnc  .flat
        call CornersT           ; TU0..TV2 = its points in the picture
        call TexTri
        jmp  .next
.flat:  call Colour             ; AL = its colour in its light
        mov  [Ink], al
        call Tri
.next:  inc  esi
        jmp  .t
.out:   ret

;  Triangle ESI's three corners, from the screen tables into TX0..TW2.
Corners:
        movzx ebx, word [TA+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX0], eax
        mov  eax, [SY+ebx*4]
        mov  [TY0], eax
        mov  eax, [VW+ebx*4]
        mov  [TW0], eax
        movzx ebx, word [TB+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX1], eax
        mov  eax, [SY+ebx*4]
        mov  [TY1], eax
        mov  eax, [VW+ebx*4]
        mov  [TW1], eax
        movzx ebx, word [TC+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX2], eax
        mov  eax, [SY+ebx*4]
        mov  [TY2], eax
        mov  eax, [VW+ebx*4]
        mov  [TW2], eax
        ret

;  The wire: the three edges of every triangle that faces us - drawn over
;  everything, with no depth, so it shows what the depth hid.
Wires:  mov  byte [Ink], C_WIRE
        xor  esi, esi
.t:     cmp  si, [NT]
        jae  .out
        cmp  byte [Vis+esi], 0
        je   .next
        call Corners
        mov  eax, [TX0]         ; 0 to 1
        mov  [LX0], eax
        mov  eax, [TY0]
        mov  [LY0], eax
        mov  eax, [TX1]
        mov  [LX1], eax
        mov  eax, [TY1]
        mov  [LY1], eax
        call Line
        mov  eax, [TX2]         ; 1 to 2
        mov  [LX0], eax
        mov  eax, [TY2]
        mov  [LY0], eax
        call Line
        mov  eax, [TX0]         ; 2 to 0
        mov  [LX1], eax
        mov  eax, [TY0]
        mov  [LY1], eax
        call Line
.next:  inc  esi
        jmp  .t
.out:   ret

;  The words on the screen: the file and its counts at the top, the
;  measure under them, the keys at the foot.
;  "23 frames a second   487 triangles face us"
Caption:
        mov  si, Cap
        mov  ecx, 16
        mov  edx, 12
        mov  ah, C_TEXT
        call DrawStrS
        mov  di, Cap2
        movzx eax, word [Fps]
        call NumStr
        mov  si, TFps
        call Append
        movzx eax, word [NDrawn]
        call NumStr
        mov  si, TDrawn
        call Append
        mov  si, Cap2
        mov  ecx, 16
        mov  edx, 32
        mov  ah, C_TEXT
        call DrawStrS
        mov  si, THelp
        mov  ecx, 16
        mov  edx, SCRH-28
        mov  ah, C_TEXT
        call DrawStrS
        ret

;  DX = 3C8h takes a colour's number, then 3C9h its red, green and blue,
;  0..63 each. In: SI = a list of (number, r, g, b), ended by FFh.
SetDac: lodsb
        cmp  al, 0FFh
        je   .out
        mov  dx, 3C8h
        out  dx, al             ; this colour...
        inc  dx                 ; DX = 3C9h
        lodsb
        out  dx, al             ; ...its red
        lodsb
        out  dx, al             ; its green
        lodsb
        out  dx, al             ; its blue
        jmp  SetDac
.out:   ret
Colours db C_SKY,  20, 28, 44   ; the sky high up: deeper
        db C_BG,   34, 44, 54   ; the sky near the horizon: paler
        db C_GREY, 40, 40, 40   ; grey
        db C_FIELD, 20, 30, 16  ; the land: a dull green
        db C_SHADE, 0,  0,  0   ; black
        db C_TEXT, 63, 56, 24   ; amber
        db C_WIRE, 63, 63, 63   ; white
        db 0FFh

; ---- is this a 386? -------------------------------------------------------------
        include '..\..\ENGINE\E_CPU.INC'

; ============================================================================
;  THE PROGRAM
; ============================================================================
Boot:   call NEED386            ; an 8086 or 286 is told, and goes back to DOS
        cld
        smsw ax                 ; real mode, or a memory manager's V86?
        test al, 1
        jz   .real
        mov  dx, TV86
        jmp  Stop
.real:  mov  ax, cs             ; room above us for the tables? Where they
        add  ax, (HiEnd+15)/16  ;  end, in paragraphs from our start...
        jc   .noroom
        cmp  ax, [2]            ; ...against the PSP's word 2: the first
        jbe  .room              ;  paragraph past the memory DOS gave us
.noroom:
        mov  dx, TNoRoom
        jmp  Stop
.room:  call Trip               ; lesson 2B's trip, FIRST now: DS 4 GB long

; ---- 1. the file's name: the command line's first word, or CUBE.OBJ -------------
        mov  si, 81h            ; DOS left the command line at 81h
        mov  di, FName
.sp:    lodsb
        cmp  al, ' '
        je   .sp                ; past the spaces in front
        cmp  al, 13             ; CR: the line was empty
        je   .dflt
.nm:    stosb
        lodsb
        cmp  al, ' '
        je   .ends
        cmp  al, 13
        jne  .nm
.ends:  xor  al, al
        stosb
        jmp  .open
.dflt:  mov  si, TDflt
        mov  di, FName
.cp:    lodsb
        stosb
        test al, al
        jnz  .cp
.open:  mov  si, FName          ; the name again, as DOS's text with a '$'
        mov  di, FNameD
.cd:    lodsb
        test al, al
        jz   .cdd
        stosb
        jmp  .cd
.cdd:   mov  byte [di], '$'

        mov  ax, 3D00h          ; DOS: open a file, to read
        mov  dx, FName
        int  21h                ; AX = its handle; CF = 1: it is not there
        jnc  .opened
        mov  dx, TNoFile
        call Puts
        mov  dx, FNameD
        call Puts
        mov  dx, CrLf
        call Puts
        mov  ax, 4C01h
        int  21h
.opened:
        mov  [Fh], ax

; ---- 2. the two tables -------------------------------------------------------------
        call ReadObj
        mov  ax, [LineNo]       ; the OBJ's lines, before the MTL's are counted
        mov  [ObjLines], ax
        mov  ah, 3Eh            ; DOS: close the file
        mov  bx, [Fh]
        int  21h
        cmp  word [NT], 0
        jne  .some
        mov  dx, TNone
        call Puts
        mov  ax, 4C01h
        int  21h
.some:

; ---- 3. the materials: the MTL file the OBJ named, read after it ------------------
        cmp  byte [MtlName], 0  ; no mtllib line: every face grey
        je   .nomtl
        mov  ax, 3D00h          ; DOS: open, to read
        mov  dx, MtlName
        int  21h
        jnc  .mtl
        mov  dx, TNoMtl         ; not there: said, and the faces stay grey
        call Puts
        mov  si, MtlName
.say:   lodsb
        test al, al
        jz   .said
        mov  dl, al
        call PutChr
        jmp  .say
.said:  mov  dx, TNoMtl2
        call Puts
        mov  ah, 0
        int  16h
        jmp  .nomtl
.mtl:   mov  [Fh], ax
        xor  ax, ax             ; the reader starts again, on this file
        mov  [BufPos], ax
        mov  [BufLen], ax
        mov  [LineNo], ax
        call ReadMtl
        mov  ah, 3Eh
        mov  bx, [Fh]
        int  21h
.nomtl: call Pair               ; usemtl names -> materials

; ---- 4. the pictures: each material's map_Kd's BMP --------------------------------
        call LoadPics
        cmp  byte [Warned], 0
        je   .pics
        mov  dx, TKdOnly        ; a picture missing: its faces take their Kd
        call Puts
        mov  ah, 0
        int  16h
.pics:

;  How big is the town? R = its furthest corner from the middle: a ball of
;  radius R holds it, however it is turned, and the eye stays outside the
;  ball. In sixteenths of a metre the squares fit 32 bits.
        xor  ebx, ebx           ; EBX = the largest x*x + y*y + z*z so far
        xor  esi, esi
.r:     cmp  si, [NV]
        jae  .rr
        mov  eax, [VX+esi*4]
        sar  eax, 6             ; 1024ths of a metre -> 16ths
        imul eax, eax           ; x * x
        mov  ecx, eax
        mov  eax, [VY+esi*4]
        sar  eax, 6
        imul eax, eax           ; y * y
        add  ecx, eax
        mov  eax, [VZ+esi*4]
        sar  eax, 6
        imul eax, eax           ; z * z
        add  ecx, eax           ; ECX = this corner's distance, squared
        cmp  ecx, ebx
        jbe  .near
        mov  ebx, ecx
.near:  inc  esi
        jmp  .r
;  The square root a bit at a time, from the top bit down: set the bit,
;  and take it back if the square is then too big.
.rr:    xor  eax, eax           ; EAX = the root so far
        mov  ecx, 8000h         ; the bit being tried
.sq:    or   eax, ecx
        mov  edx, eax
        imul edx, edx           ; the root squared
        cmp  edx, ebx
        jbe  .keep              ; not too big: the bit stays
        xor  eax, ecx           ; too big: it goes
.keep:  shr  ecx, 1
        jnz  .sq
        shl  eax, 6             ; 16ths -> 1024ths
        add  eax, 1024          ; and a metre more: the root was rounded down
        mov  [Rad], eax
        call Distance

;  The caption: "TOWN.OBJ   1491 corners   2308 triangles   8 pictures"
        mov  si, FName
        mov  di, Cap
        call Append
        mov  si, TGap
        call Append
        movzx eax, word [NV]
        call NumStr
        mov  si, TCapV
        call Append
        movzx eax, word [NT]
        call NumStr
        mov  si, TCapT
        call Append
        movzx eax, word [NPic]
        call NumStr
        mov  si, TCapP
        call Append
        call List               ; the tables, on the text screen
        mov  ah, 0              ; a key...
        int  16h
        cmp  al, 27             ; ...Esc goes back to DOS
        jne  Card
        mov  ax, 4C00h
        int  21h

; ============================================================================
;  LESSON 2B's MACHINE: the mode, the memory, the gate, the trip
; ============================================================================
Card:   mov  ax, 1130h          ; BIOS: where is a font?
        mov  bh, 6              ; BH = 6: the 8 x 16 one
        push es
        int  10h                ; ES:BP = it
        mov  [FontSeg], es
        mov  [FontOff], bp
        pop  es

        mov  dword [VbeInfo], 'VBE2'    ; "answer as VBE 2"
        mov  di, VbeInfo
        mov  ax, 4F00h                  ; VBE: tell me about the card
        int  10h
        cmp  ax, 004Fh
        je   .list
        mov  dx, TNoVbe
        jmp  Stop
.list:  mov  eax, dword [VbeInfo+0Eh]   ; the list's far address
        mov  [ListPtr], eax
.find:  lfs  si, [ListPtr]              ; FS:SI = the next number in the list
        mov  cx, [fs:si]                ; CX = a mode
        cmp  cx, 0FFFFh                 ; the end, and none was ours?
        jne  .ask
        mov  dx, TNoMode
        jmp  Stop
.ask:   add  word [ListPtr], 2
        push cx
        mov  di, ModeInfo
        mov  ax, 4F01h                  ; VBE: tell me about mode CX
        int  10h
        pop  cx
        cmp  ax, 004Fh
        jne  .find
        mov  al, [ModeInfo+00h]         ; supported, graphics, linear?
        and  al, 91h
        cmp  al, 91h
        jne  .find
        cmp  word [ModeInfo+12h], SCRW
        jne  .find
        cmp  word [ModeInfo+14h], SCRH
        jne  .find
        cmp  byte [ModeInfo+19h], 8
        jne  .find
        or   cx, 4000h                  ; + the bit that asks for the buffer
        mov  [OurMode], cx
        mov  eax, dword [ModeInfo+28h]
        mov  [Lfb], eax
        movzx eax, word [ModeInfo+10h]  ; the pitch
        mov  [Pitch], eax

        mov  ax, 4300h          ; HIMEM, are you there?
        int  2Fh
        cmp  al, 80h
        jne  .noxms
        push es
        mov  ax, 4310h          ; where do I call you?
        int  2Fh
        mov  word [Xms], bx
        mov  word [Xms+2], es
        pop  es
        mov  ah, 09h            ; a block of 900 KB: the back buffer, 300,
        mov  dx, 900            ;  and the depths after it, 600
        call dword [Xms]
        cmp  ax, 1
        je   .got
.noxms: mov  dx, TNoXms
        jmp  Stop
.got:   mov  [Handle], dx
        mov  ah, 0Ch            ; lock it, and say where it is
        call dword [Xms]
        cmp  ax, 1
        jne  Free
        mov  word [Phys], bx
        mov  word [Phys+2], dx
        call A20Test
        mov  [Shut], bl
        mov  ah, 0DFh           ; open the gate
        call A20Set
        call A20Test
        cmp  bl, 0FFh
        jne  Mode
        mov  dx, TGateNo
        call Puts
        jmp  Unlock

Trip:   xor  eax, eax
        mov  ax, cs
        shl  eax, 4             ; EAX = CS * 16: our first byte, as an address
        mov  [Base], eax
        mov  word [Gdt+08h+2], ax
        mov  word [Gdt+10h+2], ax
        shr  eax, 16
        mov  byte [Gdt+08h+4], al
        mov  byte [Gdt+10h+4], al
        mov  eax, [Base]
        add  eax, Gdt
        mov  dword [GdtPtr+2], eax
        mov  [RealCs], cs
        cli
        lgdt [GdtPtr]
        mov  eax, cr0
        or   al, 1              ; PE = 1
        mov  cr0, eax
        jmp  08h:.pm
.pm:    mov  ax, 18h            ; start 0, length 4 GB
        mov  ds, ax
        mov  es, ax
        mov  eax, cr0
        and  al, 0FEh           ; PE = 0
        mov  cr0, eax
        push word [cs:RealCs]
        push word .rm
        retf
.rm:    mov  ax, cs             ; DS = ES = ours again, 4 GB long
        mov  ds, ax
        mov  es, ax
        sti
        ret

Mode:   mov  eax, [Phys]
        sub  eax, [Base]
        mov  [BufOff], eax      ; DS:BufOff = the back buffer
        add  eax, SCRW*SCRH
        mov  [ZOff], eax        ; DS:ZOff = the depths, right after it
        mov  ebx, [BufOff]
        add  ebx, ebx
        sub  eax, ebx           ; ZOff - 2 * BufOff: the pixel at DS:EDI
        mov  [ZDelta], eax      ;  has its depth at DS:EDI * 2 + ZDelta
        mov  eax, [Lfb]
        sub  eax, [Base]
        mov  [LfbOff], eax      ; ES:LfbOff = the card's memory

        mov  ax, 4F02h          ; VBE: 640 x 480, the linear buffer
        mov  bx, [OurMode]
        int  10h
        cmp  ax, 004Fh
        je   .shown
        mov  dx, TSetNo
        call Puts
        jmp  Give
.shown: mov  si, Colours
        call SetDac
        call Shades             ; every colour in its eight lights
        call Ticks
        mov  [Tick0], eax       ; the clock, as the frames start

; ============================================================================
;  THE FRAME
; ============================================================================
Frame:  call Turn               ; the corners first: Turn finds the horizon
        call Clear
        call Faces
        cmp  byte [Wire], 0
        je   .words
        call Wires
.words: call Caption
        call Retrace            ; while the beam goes back up...
        call Blit               ; ...the frame into the card
        inc  word [Frames]      ; one more; a second gone?
        call Ticks
        sub  eax, [Tick0]       ; EAX = ticks since the count began
        cmp  eax, 18            ; 18.2 a second
        jb   .turn
        mov  ecx, eax
        imul ecx, 10            ; ticks * 10...
        movzx eax, word [Frames]
        imul eax, 182           ; ...against frames * 182:
        xor  edx, edx
        div  ecx                ; frames * 18.2 / ticks = frames a second
        mov  [Fps], ax
        mov  word [Frames], 0
        call Ticks
        mov  [Tick0], eax
.turn:  cmp  byte [Still], 0
        jne  .key
        add  word [AngA], 0C0h  ; the eye goes on round the town
.key:   mov  ah, 1              ; a key waiting?
        int  16h
        jz   Frame
        mov  ah, 0
        int  16h                ; AL = the key, AH = its scan code
        cmp  al, 27             ; Esc
        je   Bye
        cmp  al, ' '            ; Space: stop, or go on
        jne  .w
        xor  byte [Still], 1
        jmp  Frame
.w:     or   al, 20h            ; W or w
        cmp  al, 'w'
        jne  .up
        xor  byte [Wire], 1
        jmp  Frame
.up:    cmp  ah, 48h            ; the up arrow: nearer
        jne  .down
        cmp  byte [Zoom], 5     ; 1.25 R at the nearest
        jbe  Frame
        dec  byte [Zoom]
        call Distance
        jmp  Frame
.down:  cmp  ah, 50h            ; the down arrow: further
        jne  .pgup
        cmp  byte [Zoom], 24    ; 6 R at the furthest
        jae  Frame
        inc  byte [Zoom]
        call Distance
        jmp  Frame
.pgup:  cmp  ah, 49h            ; Page Up: the eye higher, looking down more
        jne  .pgdn
        cmp  byte [AngB+1], 56  ; 79 degrees at most
        jae  Frame
        add  byte [AngB+1], 4
        jmp  Frame
.pgdn:  cmp  ah, 51h            ; Page Down: lower, nearer the ground
        jne  Frame
        cmp  byte [AngB+1], 4   ; 6 degrees at least
        jbe  Frame
        sub  byte [AngB+1], 4
        jmp  Frame

;  In C:   dist = rad * zoom / 4;   nearest = dist - rad;
;  No corner is further than R from the middle, so none is nearer the
;  eye than DIST - R.
Distance:
        movzx eax, byte [Zoom]
        imul eax, [Rad]
        shr  eax, 2             ; R * zoom / 4
        mov  [Dist], eax
        sub  eax, [Rad]
        mov  [Nearest], eax     ; nearer than this no corner comes
        ret

;  EAX = the BIOS's clock: ticks since midnight, 18.2 a second, at 0040:006C.
Ticks:  push fs
        mov  ax, 40h
        mov  fs, ax
        mov  eax, [fs:6Ch]
        pop  fs
        ret

; ============================================================================
;  EVERYTHING GIVEN BACK
; ============================================================================
Bye:    mov  ax, 3              ; text mode
        int  10h
Give:   cmp  byte [Shut], 0FFh  ; was the gate shut when we came?
        jne  Unlock
        mov  ah, 0DDh
        call A20Set
Unlock: mov  ah, 0Dh            ; unlock the block
        mov  dx, [Handle]
        call dword [Xms]
Free:   mov  ah, 0Ah            ; and give it back to HIMEM
        mov  dx, [Handle]
        call dword [Xms]
        mov  ax, 4C00h
        int  21h

;  Before anything was taken: say why, and back to DOS.
Stop:   call Puts
        mov  ax, 4C01h
        int  21h

; ---- the data ---------------------------------------------------------------
Fh      dw 0                    ; the file's handle
BufPos  dw 0                    ; the next character in Buf
BufLen  dw 0                    ; how many Buf holds
LineNo  dw 0                    ; lines read
Got     db 0
Minus   db 0
Digits  db 0
NV      dw 0                    ; corners in the table
NT      dw 0                    ; triangles in the table
NFace   dw 0                    ; f lines
NSkip   dw 0                    ; lines passed over
NCor    dw 0                    ; corners of the face being read
Rad     dd 0                    ; the furthest corner from the middle
Dist    dd 0                    ; the eye's distance
Nearest dd 0                    ; no corner comes nearer than this
Hor     dd 0                    ; the horizon's row on the screen
Zoom    db 7                    ; Dist = Rad * Zoom / 4
Wire    db 0                    ; 1: the wire drawn
NSkipM  dw 0                    ; MTL lines passed over
ObjLines dw 0                   ; the OBJ's lines
NUse    dw 0                    ; usemtl names met
UseNow  db 0FFh                 ; the name the faces are made of now: none
NMat    dw 0                    ; materials in the MTL
MtlName db 80 dup (0)           ; the mtllib line's file: none yet
NVT     dw 0                    ; picture points in the table
NVN     dw 0                    ; normals in the table
LNow    db 0                    ; the light of the face being cut
MapNm   db MAXM*NAMELEN dup (0) ; each material's map_Kd: none yet
MatPic  db MAXM dup (0)         ; ...and its picture, from one: none
NPic    dw 0                    ; pictures loaded
PalN    dw 0                    ; the first one's colours: the town's palette
Warned  db 0                    ; 1: a picture was not loaded
TexNow  dd 0                    ; the picture being drawn with
Lev     db 0                    ; the light of the face being drawn
R6      db 0                    ; a Kd in the DAC's 0..63
G6      db 0
NDrawn  dw 0                    ; triangles that face us, this frame
Frames  dw 0                    ; frames since the count began
Fps     dw 0                    ; frames a second, last counted
Tick0   dd 0                    ; the clock when the count began
ZOff    dd 0                    ; the depths, as DS's offset
ZDelta  dd 0                    ; a pixel's depth at DS:EDI * 2 + ZDelta
TU0     dd 0                    ; a triangle's corners in the picture,
TV0     dd 0                    ;  texels * 65536
TU1     dd 0
TV1     dd 0
TU2     dd 0
TV2     dd 0
TW0     dd 0                    ; and how near each is: w, in 256ths
TW1     dd 0
TW2     dd 0
SX01    dd 0                    ; the slopes down its three edges: x, u, v, w
SU01    dd 0
SV01    dd 0
SW01    dd 0
SX02    dd 0
SU02    dd 0
SV02    dd 0
SW02    dd 0
SX12    dd 0
SU12    dd 0
SV12    dd 0
SW12    dd 0
RowY    dd 0                    ; the row being drawn
XA      dd 0                    ; its two ends: x, u, v and w at each
UA0     dd 0
VA0     dd 0
WA0     dd 0
XB      dd 0
UB0     dd 0
VB0     dd 0
WB0     dd 0
XL      dd 0                    ; the left end, in pixels
Cut     dd 0                    ; pixels cut off on the left
StepU   dd 0                    ; u's, v's and w's step from pixel to pixel
StepV   dd 0
StepW   dd 0
Still   db 0                    ; 1: the turning stopped
AngA    dw 0                    ; the turns, in 256ths of a circle * 256
AngB    dw 1800h                ; looking down at 34 degrees
SinA    dd 0
CosA    dd 0
SinB    dd 0
CosB    dd 0
X1      dd 0
Y2      dd 0
Z1      dd 0
TX0     dd 0                    ; a triangle's corners on the screen
TY0     dd 0
TX1     dd 0
TY1     dd 0
TX2     dd 0
TY2     dd 0
S01     dd 0                    ; its edges' slopes, 16.16
S02     dd 0
S12     dd 0
LX0     dd 0                    ; a line's ends
LY0     dd 0
LX1     dd 0
LY1     dd 0
DXa     dd 0
DYa     dd 0
SXs     dd 0
SYs     dd 0
Ink     db 0                    ; the colour drawing now
FontOff dw 0                    ; the BIOS's 8 x 16 font
FontSeg dw 0
ListPtr dd 0                    ; lesson 2B's
OurMode dw 0
Lfb     dd 0
Pitch   dd 0
Xms     dd 0
Handle  dw 0
Phys    dd 0
Shut    db 0
Base    dd 0
RealCs  dw 0
BufOff  dd 0                    ; the back buffer, as DS's offset
LfbOff  dd 0                    ; the card's memory, as ES's offset

        align 8
Gdt     dw 0, 0, 0, 0                   ; 00h: empty, by the rules
        dw 0FFFFh, 0                    ; 08h: our code, 64K
        db 0, 9Ah, 00h, 0
        dw 0FFFFh, 0                    ; 10h: our data, 64K
        db 0, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 18h: FLAT - start 0, all 4 GB
        db 0, 92h, 0CFh, 0
GdtPtr: dw 4*8-1
        dd 0

; ---- room, not file: reserved after the program's last byte -------------------
FName   rb 80                   ; the file's name, ended by 0
FNameD  rb 80                   ; the same, ended by '$'
NumBuf  rb 16
NumTxt  rb 16
Cap     rb 120                  ; the caption
Cap2    rb 80                   ; the measure under it
Text    rb LINEMAX+2            ; a line of the file
Buf     rb BUFSZ                ; what DOS read
Cor     rw MAXC                 ; one face's corners...
CorT    rw MAXC                 ; ...their picture points...
CorN    rw MAXC                 ; ...and their normals
NameNow rb NAMELEN              ; a usemtl name being looked for
UseNm   rb MAXM*NAMELEN         ; the usemtl names, 16 bytes each
UseMat  rb MAXM                 ; ...and the material each one is
MatNm   rb MAXM*NAMELEN         ; THE MTL: the materials' names...
KdR     rd MAXM                 ; ...and their Kd, in 1024ths
KdG     rd MAXM
KdB     rd MAXM
VNX     rd MAXVN                ; THE NORMALS, a unit long, in 1024ths
VNY     rd MAXVN
VNZ     rd MAXVN
Hdr     rb 54                   ; a BMP's two headers
Pal     rb 4*PICCOLS            ; the first picture's palette: the town's
PicBuf  rb PICSZ*PICSZ          ; a picture, on its way up
VbeInfo rb 512
ModeInfo rb 256

;  THE TABLES - above our 64K, from DS:10000h. Not in the file, and not in
;  our segment: DS, 4 GB long since the trip, reaches them with a 32-bit
;  offset. Boot asks DOS's word in the PSP whether the memory is ours.
        virtual at 10000h
VX      rd MAXV                 ; THE CORNERS, in 1024ths
VY      rd MAXV
VZ      rd MAXV
SX      rd MAXV                 ; ...where each is on the screen
SY      rd MAXV
VW      rd MAXV                 ; ...and how near: w, in 256ths
TA      rw MAXT                 ; THE TRIANGLES: three corner numbers each,
TB      rw MAXT                 ;  from nought...
TC      rw MAXT
UA      rw MAXT                 ; ...their three picture points...
UB      rw MAXT
UC      rw MAXT
Vis     rb MAXT                 ; ...1: it faces us
TM      rb MAXT                 ; ...its usemtl name, FFh: none
TL      rb MAXT                 ; ...its light, 0..7
VU      rd MAXVT                ; THE PICTURE POINTS, in 1024ths
VV      rd MAXVT
Pics    rb MAXPIC*PICSZ*PICSZ   ; THE PICTURES: 64 x 64 texels each
HiEnd:
        end virtual
