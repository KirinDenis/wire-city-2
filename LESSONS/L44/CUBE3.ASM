; ============================================================================
;  CUBE3.ASM - Lesson 2C, step 3. Step 2's reader, and a picture on the
;  faces: the third table, vt, and the MTL's map_Kd.
;
;      FASM CUBE3.ASM CUBE3.COM
;      CUBE3               reads DICE.OBJ, DICE.MTL and the DICE.BMP it names
;      CUBE3 NAME.OBJ      reads another
;
;  THREE NEW THINGS:
;
;      vt 0.25 0.5          the OBJ: a point in the PICTURE - u across, v UP,
;                           0 to 1 over the whole picture, whatever its size
;      f 1/2 2/3 3/8        the OBJ: each corner is now v/vt - a point in
;                           space and a point in the picture, two numbers
;      map_Kd DICE.BMP      the MTL: the picture the colour comes from
;
;  WHY A THIRD TABLE. The cube has 8 corners; DICE.BMP's cross has 14
;  points. Where three faces meet at one corner of the cube, the cross has
;  them apart - the same corner in space is three places in the picture.
;  So the points in space and the points in the picture are numbered
;  separately, and a face's corner names one of each. (A corner may name a
;  third, v/vt/vn - the NORMAL, the way a smooth surface faces. This
;  reader passes it over, as it does v//vn, a corner with no vt.)
;
;  UV MAPPING. Each corner of a triangle gets a point of the picture; along
;  every row of the triangle u and v move evenly from one edge to the
;  other, and each pixel takes the picture's pixel - the TEXEL - at (u, v).
;  Evenly on the SCREEN is not evenly on the face when the face leans away:
;  this is AFFINE mapping, and up close the two triangles of a square face
;  bend the picture at their diagonal. The cure, dividing by the distance
;  at every pixel, is PERSPECTIVE-CORRECT mapping - another lesson.
;
;  THE PICTURE is an uncompressed 8-bit BMP: a header, a palette, and the
;  pixels a byte each. Its rows are stored BOTTOM FIRST - the same way up
;  as v - so the row a texel is on is v * the height, as it comes. The
;  palette goes into the DAC from register 0; a picture of more than 224
;  colours would reach the materials' registers and is refused.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER:
;
;      THE DISK HOLDS LETTERS, NOT NUMBERS - in the OBJ and the MTL. The
;      BMP is the other kind of file: its numbers ARE bytes, and DOS reads
;      the 16384 pixels straight into memory, nothing turned. A text file
;      is for people and costs the processor its digits; a binary file is
;      for the processor and costs people a program to see it.
;
;  WHAT IS BORROWED: step 2 whole, and through it lesson 2B's LFB.ASM.
;
;  Owlos - legacy software modernization - https://owlos.sk
; ============================================================================
format binary as 'com'
        org  100h

SCRW    = 640                   ; the screen, as lesson 2B set it
SCRH    = 480
FOCAL   = 440                   ; lesson 2B's lens: 72 degrees across
MAXV    = 256                   ; the most corners this reader keeps
MAXT    = 512                   ; the most triangles
MAXC    = 16                    ; the most corners in one face
MAXM    = 16                    ; the most materials, and usemtl names
NAMELEN = 16                    ; a name's room: 15 letters and a 0
MATDAC  = 224                   ; material m is DAC register 224 + m
MAXVT   = 256                   ; the most picture points
TEXMAX  = 16384                 ; the most texels: 128 x 128
NOVT    = 0FFFFh                ; a corner with no picture point
BUFSZ   = 512                   ; DOS reads the file this much at a time
LINEMAX = 200                   ; the longest line kept; the rest is dropped
C_BG    = 250                   ; the colours: the background...
C_FACE  = 251                   ;  ...a face
C_WIRE  = 252                   ;  ...the wire
C_SHADE = 253                   ;  ...the letters' shadow
C_TEXT  = 254                   ;  ...the letters

        jmp  Boot               ; over the data and the routines

; ---- the text ---------------------------------------------------------------
CrLf    db 13, 10, '$'
TDflt   db 'DICE.OBJ', 0        ; the file, when the command line names none
WVt     db 'vt ', 0
WMapKd  db 'map_Kd ', 0
TBadVt  db ': a vt line needs two numbers', 13, 10, '$'
TBadT   db ': a face names a picture point that is not there', 13, 10, '$'
TFullVt db ': more picture points than this reader keeps (256)', 13, 10, '$'
TNoBmp  db 'Cannot open the picture: $'
TBadBmp db 'The picture is not an uncompressed 8-bit BMP of 8 to 128 pixels a side,', 13, 10
        db 'a power of two each way, bottom row first, 224 colours at most.', 13, 10, '$'
TKdOnly db 'The faces take their Kd instead. A key.$'
TColT   db "THE PICTURE'S POINTS, vt      u      v$"
TPic    db 'the picture, map_Kd: $'
TPicX   db ' x $'
TPicC   db ' pixels, $'
TPicN   db ' colours$'
TCapVt  db ' picture points (vt)   ', 0
WMtllib db 'mtllib ', 0         ; the words this step looks for
WUsemtl db 'usemtl ', 0
WNewmtl db 'newmtl ', 0
WKd     db 'Kd ', 0
TNoMtl  db 'Cannot open the materials: $'
TNoMtl2 db ' - the faces stay grey.', 13, 10, 'A key.$'
TBadKd  db ' of the MTL: a Kd line needs three numbers', 13, 10, '$'
TFullM  db ' of the MTL: more materials than this reader keeps (16)', 13, 10, '$'
TFullU  db ': more usemtl names than this reader keeps (16)', 13, 10, '$'
TColM   db 'THE MATERIALS, Kd   red   green    blue   DAC$'
TNoName db '(none)', 0
TCapM   db ' materials', 0
TNoFile db 'Cannot open the file: $'
TLine   db 'line $'
TBadV   db ': a v line needs three numbers', 13, 10, '$'
TBadF   db ': a face names a corner that is not there', 13, 10, '$'
TFew    db ': a face needs three corners at least', 13, 10, '$'
TFullV  db ': more corners than this reader keeps (256)', 13, 10, '$'
TFullT  db ': more triangles than this reader keeps (512)', 13, 10, '$'
TNone   db 'No faces in the file: nothing to draw.', 13, 10, '$'
THead   db ' - two tables, read with DOS a line at a time', 13, 10, '$'
TLines  db ' lines: $'
TCorn   db ' corners (v), $'
TFaces  db ' faces (f) = $'
TTris   db ' triangles; $'
TSkip   db ' lines skipped', 13, 10, '$'
TColV   db 'THE CORNERS, v          x       y       z$'
TColF   db 'THE FACES, f      corners, v/vt$'
TMore   db '   ... and more$'
TKey    db 'a key: the cube in 640 x 480       Esc: back to DOS$'
TNoVbe  db 'This card has no VESA BIOS: 4F00h was not answered.', 13, 10, '$'
TNoMode db 'The card offers no 640 x 480 x 8 with a linear frame buffer.', 13, 10, '$'
TV86    db 'Virtual 8086: a memory manager owns the processor, not us.', 13, 10, '$'
TNoXms  db 'No HIMEM, or not 300 KB free above 1 MB.', 13, 10, '$'
TGateNo db 'The A20 gate would not open.', 13, 10, '$'
TSetNo  db 'The card refused the mode: 4F02h did not answer 004Fh.', 13, 10, '$'
TCapV   db ' corners (v)   ', 0
TCapT   db ' triangles (f)', 0
THelp   db 'W  wire and numbers    SPACE  stop    UP DOWN  nearer, further    ESC  DOS', 0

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
;  THE OBJ FILE - the two tables
; ============================================================================
;  In C:
;      while (fgets(line, ...)) {
;          if (line is "v x y z")   corner[nv++] = {x, y, z};
;          else if (line is "vt u v") point[nvt++] = {u, v};
;          else if (line is "f a/ta b/tb c/tc ...")
;              for (k = 1; k + 1 < n; k++)          /* the fan */
;                  tri[nt++] = {c[0], c[k], c[k+1], t[0], t[k], t[k+1], use};
;          else if (line is "mtllib NAME") strcpy(mtlfile, NAME);
;          else if (line is "usemtl NAME") use = the number of NAME;
;          else skipped++;
;      }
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
        mov  di, WMtllib        ; mtllib: where the materials are
        call Is
        je   .lib
        mov  di, WUsemtl        ; usemtl: what the next faces are made of
        call Is
        je   .use
        inc  word [NSkip]       ; anything else: # o s g vn ... passed over
        jmp  .line

; ---- vt u v: THE THIRD TABLE, a point in the picture ------------------------------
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
        jmp  .line              ; a third number, w, is passed over
.badt2: pop  eax
.badt:  mov  dx, TBadVt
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
;  The name is looked for among those met already; a new one is added. Its
;  number goes on every triangle until the next usemtl.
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

; ---- f a b c ...: a face, cut into a fan of triangles ----------------------------
.f:     add  si, 2              ; past the "f "
        mov  word [NCor], 0
.corn:  call Whole              ; EAX = a corner's number
        jc   .fan               ; no more numbers: the face is all here
        test eax, eax           ; less than nought: counted from the END -
        jns  .one               ;  -1 is the last corner read so far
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
        mov  word [CorT+bx], NOVT       ; and its picture point: none yet
        inc  word [NCor]
        cmp  byte [si], '/'     ; "v/vt": a picture point follows
        jne  .past
        inc  si
        cmp  byte [si], '/'     ; "v//vn": a normal, and no picture point
        je   .past
        push bx
        call Whole              ; EAX = the vt's number
        pop  bx
        jc   .past
        test eax, eax           ; counted from the end, as v can be
        jns  .t1
        movzx edx, word [NVT]
        lea  eax, [eax+edx+1]
.t1:    dec  eax                ; from one in the file, nought in the table
        movzx edx, word [NVT]
        cmp  eax, edx
        jb   .tok
        mov  dx, TBadT
        jmp  Fail
.tok:   mov  [CorT+bx], ax
.past:  cmp  byte [si], ' '     ; past the rest of this corner: "/5", a normal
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
        mov  cx, 1              ; CX = k: the fan's triangles are 0, k, k+1
.tri:   mov  bx, [NT]
        cmp  bx, MAXT
        jb   .troom
        mov  dx, TFullT
        jmp  Fail
.troom: add  bx, bx             ; BX = the triangle's place, in words
        mov  ax, [Cor]
        mov  [TA+bx], ax        ; its first corner: always the face's first
        mov  di, cx
        add  di, di
        mov  ax, [Cor+di]
        mov  [TB+bx], ax        ; its second: corner k
        mov  ax, [Cor+di+2]
        mov  [TC+bx], ax        ; its third: corner k + 1
        mov  ax, [CorT]         ; and their three picture points
        mov  [UA+bx], ax
        mov  ax, [CorT+di]
        mov  [UB+bx], ax
        mov  ax, [CorT+di+2]
        mov  [UC+bx], ax
        shr  bx, 1
        mov  al, [UseNow]
        mov  [TM+bx], al        ; and the usemtl name it is made of
        inc  word [NT]
        inc  cx
        mov  ax, cx
        inc  ax
        cmp  ax, [NCor]         ; k + 1 still a corner of the face?
        jb   .tri
        jmp  .line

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

;  map_Kd NAME: this material's colour comes from a picture. This reader
;  keeps ONE picture - the first map_Kd's - and every material with a
;  map_Kd line is drawn with it.
.map:   cmp  word [NMat], 0
        je   .line
        movzx ebx, word [NMat]
        mov  byte [MatTex+ebx-1], 1     ; the material being read has one
        cmp  byte [MapName], 0  ; a picture kept already?
        jne  .line
        call SkipSp
        mov  di, MapName
        mov  cx, 79
.mc:    lodsb
        cmp  al, ' '
        je   .me
        test al, al
        jz   .me
        stosb
        loop .mc
.me:    mov  byte [di], 0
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

;  Each material's colour into its DAC register: Kd * 63, rounded.
;  In C:   dac = (kd * 63 + 512) / 1024;   kd in 1024ths, dac 0..63
SetMats:
        xor  ebx, ebx           ; EBX = a material
.m:     cmp  bx, [NMat]
        jae  .out
        mov  dx, 3C8h
        mov  al, bl
        add  al, MATDAC         ; register 224 + m
        out  dx, al
        inc  dx                 ; 3C9h: red, green, blue
        mov  eax, [KdR+ebx*4]
        call .six
        out  dx, al
        mov  eax, [KdG+ebx*4]
        call .six
        out  dx, al
        mov  eax, [KdB+ebx*4]
        call .six
        out  dx, al
        inc  ebx
        jmp  .m
.out:   ret
.six:   imul eax, 63            ; 0..1024 -> 0..64512
        add  eax, 512           ; rounded
        sar  eax, 10            ; / 1024: 0..63
        jns  .lo
        xor  eax, eax           ; a Kd below nought: black
.lo:    cmp  eax, 63
        jbe  .hi
        mov  eax, 63            ; above one: as bright as the DAC goes
.hi:    ret

; ============================================================================
;  THE PICTURE - a BMP, read with DOS as it lies
; ============================================================================
;  The file, by offset:
;      00h  'BM'                        0Ah  dd where the pixels start
;      12h  dd the width                16h  dd the height: above nought,
;      1Ch  dw bits a pixel                     the bottom row comes first
;      1Eh  dd compression: 0, none     2Eh  dd colours used: 0 means 256
;      36h  the palette, 4 bytes a colour: blue, green, red, nought
;  and then the rows. A width of 8 or more is a multiple of 4, so no row is
;  padded and the pixels are one block: width * height bytes.
;  Out: CF = 0 and TexOk = 1; or CF = 1, and BL = 1 not there, 2 not ours
LoadBmp:
        mov  ax, 3D00h          ; DOS: open, to read
        mov  dx, MapName
        int  21h                ; AX = the handle
        mov  bl, 1              ; why, if it failed: not there
        jc   .fail
        mov  [Fh], ax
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
        mov  eax, dword [Hdr+12h]     ; the width
        call .pow               ; 8, 16, 32, 64 or 128: CL = its power of two
        jc   .bad
        mov  [TexW], eax
        mov  [TexWsh], cl
        dec  eax
        mov  [TexWm], eax       ; width - 1: the mask that keeps u inside
        mov  eax, dword [Hdr+16h]     ; the height, bottom row first
        call .pow
        jc   .bad
        mov  [TexH], eax
        dec  eax
        mov  [TexHm], eax
        mov  eax, dword [Hdr+2Eh]     ; the colours it uses...
        test eax, eax
        jnz  .n
        mov  eax, 256           ; ...0: all 256
.n:     cmp  eax, MATDAC        ; past register 223 the materials begin
        ja   .bad
        mov  [TexN], ax
        shl  ax, 2              ; four bytes a colour
        mov  cx, ax
        mov  ah, 3Fh            ; DOS: read the palette, right after
        mov  bx, [Fh]
        mov  dx, Pal
        int  21h
        jc   .bad
        mov  ax, 4200h          ; DOS: go to an offset from the start...
        mov  bx, [Fh]
        mov  dx, word [Hdr+0Ah] ; ...CX:DX = where the pixels start
        mov  cx, word [Hdr+0Ch]
        int  21h
        jc   .bad
        mov  eax, [TexW]
        imul eax, [TexH]        ; EAX = width * height: every pixel
        mov  cx, ax
        mov  ah, 3Fh            ; DOS: all of them, straight into Tex -
        mov  bx, [Fh]           ;  bytes that need no turning into numbers
        mov  dx, Tex
        int  21h
        jc   .bad
        cmp  ax, cx             ; all there?
        jne  .bad
        mov  ah, 3Eh            ; DOS: close it
        mov  bx, [Fh]
        int  21h
        mov  byte [TexOk], 1
        clc
        ret
.bad:   mov  ah, 3Eh
        mov  bx, [Fh]
        int  21h
        mov  bl, 2              ; why: not a picture this reader takes
.fail:  stc
        ret
;  Is EAX 8, 16, 32, 64 or 128? CF = 0 and CL = its power of two if so.
.pow:   mov  cl, 3
.p:     mov  edx, 1
        shl  edx, cl            ; EDX = 2 to the CL
        cmp  eax, edx
        je   .yes
        inc  cl
        cmp  cl, 7
        jbe  .p
        stc
        ret
.yes:   clc
        ret

;  The picture's palette into the DAC from register 0. The DAC moves on to
;  the next register by itself after each blue.
SetPic: cmp  byte [TexOk], 0
        je   .out
        mov  dx, 3C8h
        xor  al, al
        out  dx, al             ; from register 0
        inc  dx                 ; DX = 3C9h
        mov  si, Pal
        mov  cx, [TexN]
.c:     mov  al, [si+2]         ; red - the BMP keeps blue, green, red
        shr  al, 2              ; 0..255 -> the DAC's 0..63
        out  dx, al
        mov  al, [si+1]         ; green
        shr  al, 2
        out  dx, al
        mov  al, [si]           ; blue
        shr  al, 2
        out  dx, al
        add  si, 4
        loop .c
.out:   ret

;  Is triangle ESI drawn with the picture? CF = 1 if the picture is loaded,
;  its material has a map_Kd, and all three corners have a vt.
Textured:
        cmp  byte [TexOk], 0
        je   .no
        movzx ebx, byte [TM+esi]        ; its usemtl name
        cmp  bl, 0FFh
        je   .no
        mov  bl, [UseMat+bx]            ; its material
        cmp  bl, 0FFh
        je   .no
        cmp  byte [MatTex+bx], 0        ; with a picture?
        je   .no
        cmp  word [UA+esi*2], NOVT
        je   .no
        cmp  word [UB+esi*2], NOVT
        je   .no
        cmp  word [UC+esi*2], NOVT
        je   .no
        stc
        ret
.no:    clc
        ret

;  Triangle ESI's three picture points into TU0..TV2, in texels * 65536.
;  In C:   tu = clamp(vt.u * width * 65536);   tv = clamp(vt.v * height * 65536);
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
.uv:    mov  eax, [VU+ebx*4]    ; u, in 1024ths
        imul eax, [TexW]        ; * the width: texels, in 1024ths
        shl  eax, 6             ; * 64: in 65536ths
        mov  ecx, [TexW]
        call .clamp
        push eax
        mov  eax, [VV+ebx*4]    ; v the same, by the height
        imul eax, [TexH]
        shl  eax, 6
        mov  ecx, [TexH]
        call .clamp
        mov  edx, eax
        pop  eax
        ret
;  EAX kept between 0 and the last texel: u = 1 is the picture's right
;  edge, its last column - not the first column again.
.clamp: test eax, eax
        jns  .c1
        xor  eax, eax
.c1:    shl  ecx, 16
        dec  ecx                ; ECX = size * 65536 - 1
        cmp  eax, ecx
        jbe  .c2
        mov  eax, ecx
.c2:    ret

;  The DAC register triangle ESI is filled with: its material's, or grey.
Colour: mov  al, C_FACE
        movzx ebx, byte [TM+esi]        ; its usemtl name
        cmp  bl, 0FFh                   ; none: before any usemtl
        je   .out
        mov  bl, [UseMat+bx]            ; the name's material
        cmp  bl, 0FFh                   ; none: not in the MTL
        je   .out
        mov  al, bl
        add  al, MATDAC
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
        mov  cx, 5
        call PutNum
        mov  dx, TLines
        call Puts
        movzx eax, word [NV]
        xor  cx, cx
        call PutNum
        mov  dx, TCorn
        call Puts
        movzx eax, word [NFace]
        xor  cx, cx
        call PutNum
        mov  dx, TFaces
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
        mov  dx, 0330h          ; row 3, column 48
        call Cursor
        mov  dx, TColF
        call Puts

        xor  si, si             ; SI = a corner
.vrow:  cmp  si, [NV]
        jae  .mats
        cmp  si, 8              ; eight rows fit, above the third table
        jae  .vmore
        mov  dx, si
        add  dh, dl             ; DH = 4 + the corner: its row
        add  dh, 4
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

.mats:  cmp  byte [TexOk], 0     ; row 2: the picture, if it came
        je   .pts
        mov  dx, 0200h
        call Cursor
        mov  dx, TPic
        call Puts
        mov  si, MapName
        mov  cx, 13
        call PutName
        mov  eax, [TexW]
        xor  cx, cx
        call PutNum
        mov  dx, TPicX
        call Puts
        mov  eax, [TexH]
        xor  cx, cx
        call PutNum
        mov  dx, TPicC
        call Puts
        movzx eax, word [TexN]
        xor  cx, cx
        call PutNum
        mov  dx, TPicN
        call Puts

.pts:   mov  dx, 0D00h          ; row 13: THE THIRD TABLE, two to a row
        call Cursor
        mov  dx, TColT
        call Puts
        xor  si, si             ; SI = a picture point
.trow:  cmp  si, [NVT]
        jae  .faces
        cmp  si, 18             ; nine rows of two fit
        jae  .faces
        mov  dx, si
        shr  dx, 1
        mov  dh, dl
        add  dh, 14             ; DH = its row: 14 + point / 2
        mov  dl, 0
        test si, 1
        jz   .tcol
        mov  dl, 24             ; the odd ones in the second column
.tcol:  call Cursor
        push si
        movzx eax, si
        inc  eax                ; numbered from one, as f's /vt counts
        mov  cx, 4
        call PutNum
        pop  si
        push si
        movzx ebx, si
        mov  eax, [VU+ebx*4]
        call PutFix
        pop  si
        push si
        movzx ebx, si
        mov  eax, [VV+ebx*4]
        call PutFix
        pop  si
        inc  si
        jmp  .trow

.faces: xor  si, si             ; SI = a triangle
.frow:  cmp  si, [NT]
        jae  .key
        cmp  si, 18
        jae  .fmore
        mov  dx, si
        mov  dh, dl
        add  dh, 4
        mov  dl, 48
        call Cursor
        push si
        movzx eax, si
        inc  eax
        mov  cx, 4
        call PutNum
        pop  si
        mov  bx, si
        add  bx, bx
        push si
        push bx
        mov  ax, [TA+bx]        ; the first corner, v/vt
        mov  dx, [UA+bx]
        call PutVVt
        pop  bx
        push bx
        mov  ax, [TB+bx]
        mov  dx, [UB+bx]
        call PutVVt
        pop  bx
        mov  ax, [TC+bx]
        mov  dx, [UC+bx]
        call PutVVt
        pop  si
        inc  si
        jmp  .frow
.fmore: mov  dx, 1630h          ; row 22, column 48
        call Cursor
        mov  dx, TMore
        call Puts
.key:   mov  dx, 1800h          ; the last row
        call Cursor
        mov  dx, TKey
        call Puts
        ret
;  A face's corner as the file wrote it: AX = v, DX = vt, both from
;  nought, DX = NOVT if none. "   1/2  ": v in 4 columns, then /vt in 4.
PutVVt: push dx
        movzx eax, ax
        inc  eax                ; back to the file's numbering: from one
        mov  cx, 4
        call PutNum
        pop  dx
        mov  cx, 4              ; CX = the columns /vt takes
        cmp  dx, NOVT
        je   .pad
        movzx eax, dx
        inc  eax
        mov  di, NumTxt
        mov  byte [di], '/'
        inc  di
        call NumStr             ; "/2"
        mov  byte [di], '$'
        mov  ax, di
        sub  ax, NumTxt         ; AX = its length
        sub  cx, ax             ; CX = spaces after it...
        jns  .fits
        xor  cx, cx             ; ...none, if it is longer
.fits:  push cx
        mov  dx, NumTxt
        call Puts
        pop  cx
.pad:   jcxz .out
.sp:    push cx
        mov  dl, ' '
        call PutChr
        pop  cx
        loop .sp
.out:   ret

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

;  The whole buffer, one colour. REP STOSD: 76800 double words, from ES:EDI.
Clear:  mov  edi, [BufOff]
        mov  ecx, SCRW*SCRH/4   ; ECX = 76800 double words
        mov  eax, C_BG*01010101h ; four pixels of the background at once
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
;  A TRIANGLE, FILLED - a row at a time
; ============================================================================
;  In: (TX0,TY0) (TX1,TY1) (TX2,TY2) on the screen; [Ink] its colour.
;
;  Sorted top to bottom, the triangle has one LONG edge, 0 to 2, from its
;  top to its bottom, and two short ones, 0 to 1 and 1 to 2. Each row runs
;  from the long edge to whichever short edge that row crosses. An edge's x
;  on row y is x0 + (y - y0) * slope; the slope is kept in 16.16 fixed
;  point - 65536 to the pixel - so a slope of 0.37 is not 0.
;
;  In C:
;      sort so that y0 <= y1 <= y2;
;      for (y = y0; y < y2; y++) {
;          xa = x0 + (y - y0) * (x2 - x0) / (y2 - y0);          /* long  */
;          xb = y < y1 ? x0 + (y - y0) * (x1 - x0) / (y1 - y0)   /* short */
;                      : x1 + (y - y1) * (x2 - x1) / (y2 - y1);
;          memset(&buf[y*640 + min(xa,xb)], ink, |xb - xa| + 1);
;      }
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
        mov  eax, [TX2]
        sub  eax, [TX0]
        shl  eax, 16            ; (x2 - x0) in 16.16...
        cdq
        idiv ecx                ; ...over the height: the long edge's slope
        mov  [S02], eax
        mov  ecx, [TY1]
        sub  ecx, [TY0]         ; the upper short edge's height
        jz   .z01
        mov  eax, [TX1]
        sub  eax, [TX0]
        shl  eax, 16
        cdq
        idiv ecx
        mov  [S01], eax
.z01:   mov  ecx, [TY2]
        sub  ecx, [TY1]         ; the lower short edge's height
        jz   .z12
        mov  eax, [TX2]
        sub  eax, [TX1]
        shl  eax, 16
        cdq
        idiv ecx
        mov  [S12], eax
.z12:   mov  edx, [TY0]         ; EDX = y, from the top...
        test edx, edx
        jns  .rows
        xor  edx, edx           ; ...but not above the screen
.rows:  cmp  edx, [TY2]         ; past the bottom corner?
        jge  .out
        cmp  edx, SCRH          ; past the screen's bottom?
        jge  .out
        mov  eax, edx
        sub  eax, [TY0]         ; EAX = y - y0
        imul eax, [S02]         ; * the long slope
        mov  ebx, [TX0]
        shl  ebx, 16
        add  eax, ebx           ; EAX = xa, in 16.16
        cmp  edx, [TY1]         ; above the middle corner?
        jge  .low
        mov  ebx, edx
        sub  ebx, [TY0]
        imul ebx, [S01]
        mov  esi, [TX0]
        jmp  .xb
.low:   mov  ebx, edx
        sub  ebx, [TY1]
        imul ebx, [S12]
        mov  esi, [TX1]
.xb:    shl  esi, 16
        add  ebx, esi           ; EBX = xb, in 16.16
        cmp  eax, ebx
        jle  .lr
        xchg eax, ebx           ; EAX = the left end, EBX = the right
.lr:    add  eax, 8000h         ; rounded to the nearest pixel...
        sar  eax, 16            ; ...whole pixels again
        add  ebx, 8000h
        sar  ebx, 16
        test eax, eax           ; clipped to the screen's sides
        jns  .l0
        xor  eax, eax
.l0:    cmp  ebx, SCRW-1
        jle  .r0
        mov  ebx, SCRW-1
.r0:    mov  ecx, ebx
        sub  ecx, eax
        jl   .next              ; nothing of this row is on the screen
        inc  ecx                ; ECX = the row's pixels
        imul edi, edx, SCRW
        add  edi, eax
        add  edi, [BufOff]      ; ES:EDI = the row's first pixel
        mov  al, [Ink]
        rep  stos byte [edi]    ; the row, in one instruction
.next:  inc  edx
        jmp  .rows
.out:   popad
        ret
.swap01:
        mov  eax, [TX0]
        xchg eax, [TX1]
        mov  [TX0], eax
        mov  eax, [TY0]
        xchg eax, [TY1]
        mov  [TY0], eax
        ret
.swap12:
        mov  eax, [TX1]
        xchg eax, [TX2]
        mov  [TX1], eax
        mov  eax, [TY1]
        xchg eax, [TY2]
        mov  [TY1], eax
        ret

; ============================================================================
;  A TRIANGLE WITH THE PICTURE ON IT - affine: u and v move evenly
; ============================================================================
;  In: (TX, TY) on the screen and (TU, TV) in the picture for each corner,
;  TU and TV in texels * 65536.
;
;  Tri's rows, and three numbers carried down each edge instead of one: x,
;  u and v, each with its own slope. Along a row, u and v move evenly from
;  the left end to the right; each pixel takes the texel at (u, v).
;  In C:
;      for each row y, as Tri:
;          left  = edge at y: x, u, v;        right = the other edge at y
;          du = (right.u - left.u) / (right.x - left.x);    dv the same
;          for (x = left.x; x <= right.x; x++, u += du, v += dv)
;              buf[y*640 + x] = tex[(v >> 16) * width + (u >> 16)];
TexTri: pushad
        mov  eax, [TY0]         ; sorted top to bottom, as Tri does -
        cmp  eax, [TY1]         ;  each corner's u and v going with it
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
        mov  eax, [TX2]         ; the long edge's three slopes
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
        mov  [VA0], eax         ; ...its v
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
        jmp  .clip
.flat:  xor  eax, eax
        mov  [StepU], eax
        mov  [StepV], eax
.clip:  mov  esi, [UA0]         ; ESI = u, EDX = v at the left end
        mov  edx, [VA0]
        mov  eax, [XL]
        test eax, eax           ; off the screen's left side?
        jns  .r
        neg  eax                ; EAX = the pixels cut off
        mov  ecx, eax
        imul ecx, [StepU]
        add  esi, ecx           ; u and v moved on past them
        imul eax, [StepV]
        add  edx, eax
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
        mov  cl, [TexWsh]       ; CL = the width's power of two
.px:    mov  ebx, edx
        sar  ebx, 16            ; the texel's row...
        and  ebx, [TexHm]
        shl  ebx, cl            ; ...* the width
        mov  eax, esi
        sar  eax, 16            ; + its column
        and  eax, [TexWm]
        add  ebx, eax           ; EBX = the texel
        mov  al, [Tex+ebx]
        mov  [edi], al          ; the pixel takes its colour
        inc  edi
        add  esi, [StepU]          ; u and v on, a pixel's worth
        add  edx, [StepV]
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

;  Two turns: by A round the upright axis, by B round the axis across.
;  In C, for each corner:
;      x1 = (x*cosA + z*sinA) / 256;       z1 = (z*cosA - x*sinA) / 256;
;      y2 = (y*cosB - z1*sinB) / 256;      z2 = (y*sinB + z1*cosB) / 256;
;      d  = dist - z2;                     /* how far from the eye */
;      sx = 320 + x1 * 440 / d;            sy = 240 - y2 * 440 / d;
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
        mov  byte [Seen+esi], 0
        inc  esi
        jmp  .c
.out:   ret

; ============================================================================
;  THE FACES - the ones whose front is towards us
; ============================================================================
;  On the screen, y grows down: a face seen from its front goes round
;  CLOCKWISE here, and the cross product of two of its edges is below
;  nought. Nought or more, and we are looking at its back.
;  In C:
;      area = (x1-x0)*(y2-y0) - (x2-x0)*(y1-y0);
;      if (area < 0) fill(t);
Faces:  xor  esi, esi           ; ESI = a triangle
.t:     cmp  si, [NT]
        jae  .out
        mov  byte [Vis+esi], 0
        call Corners            ; TX0..TY2 = its corners on the screen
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
        call Textured           ; with the picture?
        jnc  .flat
        call CornersT           ; TU0..TV2 = its points in the picture
        call TexTri
        jmp  .next
.flat:  call Colour             ; AL = its material's DAC register
        mov  [Ink], al
        call Tri
.next:  inc  esi
        jmp  .t
.out:   ret

;  Triangle ESI's three corners, from the screen tables into TX0..TY2; and
;  each corner marked seen when the triangle is drawn.
Corners:
        movzx ebx, word [TA+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX0], eax
        mov  eax, [SY+ebx*4]
        mov  [TY0], eax
        movzx ebx, word [TB+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX1], eax
        mov  eax, [SY+ebx*4]
        mov  [TY1], eax
        movzx ebx, word [TC+esi*2]
        mov  eax, [SX+ebx*4]
        mov  [TX2], eax
        mov  eax, [SY+ebx*4]
        mov  [TY2], eax
        ret

;  The wire: the three edges of every triangle drawn - the diagonals too, so
;  the twelve triangles show - and each corner seen gets its number, the
;  number the f lines use.
Wires:  mov  byte [Ink], C_WIRE
        xor  esi, esi
.t:     cmp  si, [NT]
        jae  .nums
        cmp  byte [Vis+esi], 0
        je   .next
        movzx ebx, word [TA+esi*2]
        mov  byte [Seen+ebx], 1
        movzx ebx, word [TB+esi*2]
        mov  byte [Seen+ebx], 1
        movzx ebx, word [TC+esi*2]
        mov  byte [Seen+ebx], 1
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
.nums:  xor  esi, esi           ; ESI = a corner
.n:     cmp  si, [NV]
        jae  .out
        cmp  byte [Seen+esi], 0
        je   .nn
        mov  di, NumTxt         ; its number, from ONE, as text
        lea  eax, [esi+1]
        push esi
        call NumStr
        mov  byte [di], 0
        pop  esi
        push esi
        mov  ecx, [SX+esi*4]
        add  ecx, 5             ; beside the corner, up and to the right
        mov  edx, [SY+esi*4]
        sub  edx, 18
        mov  si, NumTxt
        mov  ah, C_TEXT
        call DrawStrS
        pop  esi
.nn:    inc  esi
        jmp  .n
.out:   ret

;  The words on the screen: the file and its counts at the top, the keys at
;  the foot.
Caption:
        mov  si, Cap
        mov  ecx, 16
        mov  edx, 12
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
Colours db C_BG,    8, 11, 16   ; a dark slate
        db C_FACE, 34, 37, 42   ; a light grey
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

; ---- 4. the picture: the first map_Kd's BMP --------------------------------------
        cmp  byte [MapName], 0  ; no map_Kd: no picture
        je   .nopic
        call LoadBmp
        jnc  .nopic             ; loaded
        cmp  bl, 1
        jne  .notours
        mov  dx, TNoBmp         ; not there: its name, said
        call Puts
        mov  si, MapName
.say2:  lodsb
        test al, al
        jz   .said2
        mov  dl, al
        call PutChr
        jmp  .say2
.said2: mov  dx, CrLf
        call Puts
        jmp  .kdonly
.notours:
        mov  dx, TBadBmp        ; there, but not a picture this reader takes
        call Puts
.kdonly:
        mov  dx, TKdOnly        ; the faces fall back on their Kd
        call Puts
        mov  ah, 0
        int  16h
.nopic:

;  How big is the model? R = its largest coordinate, either sign. The eye
;  stands 5.5 R away; UP and DOWN move it between 2.5 R and 8 R.
        xor  ebx, ebx           ; EBX = R so far
        xor  esi, esi
.r:     cmp  si, [NV]
        jae  .rr
        mov  eax, [VX+esi*4]
        call .big
        mov  eax, [VY+esi*4]
        call .big
        mov  eax, [VZ+esi*4]
        call .big
        inc  esi
        jmp  .r
.big:   cdq                     ; |EAX|: EDX = its sign, all ones or noughts
        xor  eax, edx
        sub  eax, edx
        cmp  eax, ebx
        jbe  .bb
        mov  ebx, eax
.bb:    ret
.rr:    test ebx, ebx
        jnz  .rok
        mov  ebx, 1024          ; a model of one point: call it one unit
.rok:   mov  [Rad], ebx
        call Distance

;  The caption: "CUBE.OBJ   8 corners   12 triangles"
        mov  si, FName
        mov  di, Cap
.cc:    lodsb
        test al, al
        jz   .cn
        stosb
        jmp  .cc
.cn:    mov  ax, '  '
        stosw
        stosb
        movzx eax, word [NV]
        call NumStr
        mov  si, TCapV
        call .add
        movzx eax, word [NVT]
        call NumStr
        mov  si, TCapVt
        call .add
        movzx eax, word [NT]
        call NumStr
        mov  si, TCapT
        call .add
        mov  byte [di], 0
        jmp  .shown
.add:   lodsb
        stosb
        test al, al
        jnz  .add
        dec  di
        ret
.shown: call List               ; the tables, on the text screen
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

        smsw ax                 ; real mode, or a memory manager's V86?
        test al, 1
        jz   .real
        mov  dx, TV86
        jmp  Stop
.real:  mov  ax, 4300h          ; HIMEM, are you there?
        int  2Fh
        cmp  al, 80h
        jne  .noxms
        push es
        mov  ax, 4310h          ; where do I call you?
        int  2Fh
        mov  word [Xms], bx
        mov  word [Xms+2], es
        pop  es
        mov  ah, 09h            ; a block of 300 KB: the back buffer
        mov  dx, 300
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
        jne  Trip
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

        mov  eax, [Phys]
        sub  eax, [Base]
        mov  [BufOff], eax      ; DS:BufOff = the back buffer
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
        call SetMats            ; and each material's Kd
        call SetPic             ; and the picture's palette

; ============================================================================
;  THE FRAME
; ============================================================================
Frame:  call Clear
        call Turn
        call Faces
        cmp  byte [Wire], 0
        je   .words
        call Wires
.words: call Caption
        call Retrace            ; while the beam goes back up...
        call Blit               ; ...the frame into the card
        cmp  byte [Still], 0
        jne  .key
        add  word [AngA], 0C0h  ; the turns go on: A by 3/4 of a step...
        add  word [AngB], 50h   ; ...B by 5/16, so every side comes round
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
        cmp  byte [Zoom], 5
        jbe  Frame
        dec  byte [Zoom]
        call Distance
        jmp  Frame
.down:  cmp  ah, 50h            ; the down arrow: further
        jne  Frame
        cmp  byte [Zoom], 16
        jae  Frame
        inc  byte [Zoom]
        call Distance
        jmp  Frame

;  In C:   dist = rad * zoom / 2;
Distance:
        movzx eax, byte [Zoom]
        imul eax, [Rad]
        shr  eax, 1
        mov  [Dist], eax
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
Rad     dd 0                    ; the model's largest coordinate
Dist    dd 0                    ; the eye's distance
Zoom    db 11                   ; Dist = Rad * Zoom / 2
Wire    db 0                    ; 1: the wire and the numbers drawn
NSkipM  dw 0                    ; MTL lines passed over
ObjLines dw 0                   ; the OBJ's lines
NUse    dw 0                    ; usemtl names met
UseNow  db 0FFh                 ; the name the faces are made of now: none
NMat    dw 0                    ; materials in the MTL
MtlName db 80 dup (0)           ; the mtllib line's file: none yet
NVT     dw 0                    ; picture points in the table
MapName db 80 dup (0)           ; the map_Kd line's picture: none yet
MatTex  db MAXM dup (0)         ; 1: this material has a map_Kd
TexOk   db 0                    ; 1: the picture is loaded
TexN    dw 0                    ; its colours
TexW    dd 0                    ; its width and height, texels
TexH    dd 0
TexWm   dd 0                    ; width - 1, height - 1: the masks
TexHm   dd 0
TexWsh  db 0                    ; the width's power of two
TU0     dd 0                    ; a triangle's corners in the picture,
TV0     dd 0                    ;  texels * 65536
TU1     dd 0
TV1     dd 0
TU2     dd 0
TV2     dd 0
SX01    dd 0                    ; the textured triangle's slopes: x, u, v
SU01    dd 0                    ;  down each of its three edges
SV01    dd 0
SX02    dd 0
SU02    dd 0
SV02    dd 0
SX12    dd 0
SU12    dd 0
SV12    dd 0
RowY    dd 0                    ; the row being drawn
XA      dd 0                    ; its two ends: x, u, v at each
UA0     dd 0
VA0     dd 0
XB      dd 0
UB0     dd 0
VB0     dd 0
XL      dd 0                    ; the left end, in pixels
StepU   dd 0                    ; u's and v's step from pixel to pixel
StepV   dd 0
Still   db 0                    ; 1: the turning stopped
AngA    dw 0                    ; the turns, in 256ths of a circle * 256
AngB    dw 2000h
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
Text    rb LINEMAX+2            ; a line of the file
Buf     rb BUFSZ                ; what DOS read
Cor     rw MAXC                 ; one face's corners
VX      rd MAXV                 ; THE FIRST TABLE: the corners, in 1024ths
VY      rd MAXV
VZ      rd MAXV
SX      rd MAXV                 ; ...and where each is on the screen
SY      rd MAXV
Seen    rb MAXV
TA      rw MAXT                 ; THE SECOND TABLE: triangles, three
TB      rw MAXT                 ;  corner numbers each, from nought
TC      rw MAXT
Vis     rb MAXT                 ; 1: this triangle faces us
TM      rb MAXT                 ; each triangle's usemtl name, FFh: none
NameNow rb NAMELEN              ; a usemtl name being looked for
UseNm   rb MAXM*NAMELEN         ; the usemtl names, 16 bytes each
UseMat  rb MAXM                 ; ...and the material each one is
MatNm   rb MAXM*NAMELEN         ; THE MTL: the materials' names...
KdR     rd MAXM                 ; ...and their Kd, in 1024ths
KdG     rd MAXM
KdB     rd MAXM
VU      rd MAXVT                ; THE THIRD TABLE: picture points, 1024ths
VV      rd MAXVT
CorT    rw MAXC                 ; one face's corners' picture points
UA      rw MAXT                 ; each triangle's three picture points
UB      rw MAXT
UC      rw MAXT
Hdr     rb 54                   ; the BMP's two headers
Pal     rb 4*MATDAC             ; its palette
Tex     rb TEXMAX               ; ITS PIXELS: the texels, bottom row first
VbeInfo rb 512
ModeInfo rb 256
