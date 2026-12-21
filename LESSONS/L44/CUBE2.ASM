; ============================================================================
;  CUBE2.ASM - Lesson 2C, step 2. Step 1's reader, and the materials: an
;  OBJ file names an MTL file, and its faces name the materials in it.
;
;      FASM CUBE2.ASM CUBE2.COM
;      CUBE2               reads COLOUR.OBJ, and the COLOUR.MTL it names
;      CUBE2 NAME.OBJ      reads another
;
;  THREE NEW LINES, two in the OBJ and one in the MTL:
;
;      mtllib COLOUR.MTL        the OBJ: where its materials are
;      usemtl Red               the OBJ: the faces BELOW are made of Red,
;                                        until the next usemtl
;      newmtl Red               the MTL: a material begins, by its name
;      Kd 0.8 0.08 0.06         the MTL: its colour - red, green, blue, 0..1
;
;  The two files are joined by nothing but the NAMES. So the reader keeps
;  the names it meets in usemtl lines, reads the MTL file after the OBJ,
;  and only then matches each name with a material. A name that is in no
;  material is not an error here: its faces are drawn grey, as step 1 did.
;
;  AN MTL HAS MORE IN IT - Ka, Ks, Ns, Ke, Ni, d, illum: the colour in
;  shadow, the shine, how see-through. This reader takes Kd and passes the
;  rest over, as step 1 passed over every line it did not need.
;
;  THE COLOUR INTO THE CARD. Kd is 0 to 1; the VGA's DAC takes 0 to 63 for
;  each of red, green and blue. So Kd * 63, rounded - and each material gets
;  its own DAC register, 224 and on. The face is filled with that register's
;  number; the card turns the number into the colour as the beam passes.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER:
;
;      THE DISK HOLDS LETTERS, NOT NUMBERS. "0.800000" is eight bytes; the
;      processor makes 819 of them - 0.8 in 1024ths - by multiplying by ten
;      and adding, digit after digit. And a NAME is letters that stay
;      letters: "Red" in the OBJ is matched with "Red" in the MTL byte by
;      byte, REPE CMPSB, and nothing else ties the two files together.
;
;  WHAT IS BORROWED: step 1 whole, and through it lesson 2B's LFB.ASM.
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
TDflt   db 'COLOUR.OBJ', 0      ; the file, when the command line names none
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
TColF   db 'THE FACES, f      corners usemtl$'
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
;          else if (line is "f a b c ...")
;              for (k = 1; k + 1 < n; k++)          /* the fan */
;                  tri[nt++] = {c[0], c[k], c[k+1], use};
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
        mov  di, WMtllib        ; mtllib: where the materials are
        call Is
        je   .lib
        mov  di, WUsemtl        ; usemtl: what the next faces are made of
        call Is
        je   .use
        inc  word [NSkip]       ; anything else: # o s g vn ... passed over
        jmp  .line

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
        inc  word [NCor]
.past:  cmp  byte [si], ' '     ; past the rest of this corner: "/2/5"
        je   .corn              ;  belongs to step 3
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
        inc  word [NSkipM]      ; Ns, Ka, Ks, Ke, Ni, d, illum, #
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
        cmp  si, 9              ; nine rows fit, above the materials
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
.vmore: mov  dx, 0D00h          ; row 13
        call Cursor
        mov  dx, TMore
        call Puts

.mats:  mov  dx, 0F00h          ; row 15: THE MATERIALS
        call Cursor
        mov  dx, TColM
        call Puts
        xor  si, si             ; SI = a material
.mrow:  cmp  si, [NMat]
        jae  .faces
        cmp  si, 7              ; seven rows fit
        jae  .faces
        mov  dx, si
        mov  dh, dl
        add  dh, 16             ; DH = its row
        mov  dl, 2
        call Cursor
        push si
        mov  bx, si
        shl  bx, 4
        lea  si, [MatNm+bx]
        mov  cx, 13             ; its name, 13 columns at most
        call PutName
        pop  si
        mov  dx, si
        mov  dh, dl
        add  dh, 16
        mov  dl, 15
        call Cursor
        push si
        movzx ebx, si
        mov  eax, [KdR+ebx*4]
        call PutFix
        pop  si
        push si
        movzx ebx, si
        mov  eax, [KdG+ebx*4]
        call PutFix
        pop  si
        push si
        movzx ebx, si
        mov  eax, [KdB+ebx*4]
        call PutFix
        pop  si
        push si
        movzx eax, si
        add  eax, MATDAC        ; its DAC register
        mov  cx, 6
        call PutNum
        pop  si
        inc  si
        jmp  .mrow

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
        movzx eax, word [TA+bx]
        inc  eax                ; back to the file's numbering: from one
        mov  cx, 8
        call PutNum
        pop  bx
        push bx
        movzx eax, word [TB+bx]
        inc  eax
        mov  cx, 4
        call PutNum
        pop  bx
        movzx eax, word [TC+bx]
        inc  eax
        mov  cx, 4
        call PutNum
        mov  dl, ' '
        call PutChr
        mov  dl, ' '
        call PutChr
        pop  si
        push si
        mov  bl, [TM+si]        ; its usemtl name
        mov  si, TNoName
        cmp  bl, 0FFh
        je   .fn
        xor  bh, bh
        shl  bx, 4
        lea  si, [UseNm+bx]
.fn:    mov  cx, 10
        call PutName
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
        call Colour             ; AL = its material's DAC register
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
        movzx eax, word [NT]
        call NumStr
        mov  si, TCapT
        call .add
        mov  ax, '  '
        stosw
        stosb
        movzx eax, word [NMat]
        call NumStr
        mov  si, TCapM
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
VbeInfo rb 512
ModeInfo rb 256
