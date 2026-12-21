; ============================================================================
;  PLANEG.INC - THE HANGAR: the traffic's aeroplanes read from Wavefront OBJ
;  files, and drawn with a depth for every pixel.
;
;  WHAT THE HOST BROUGHT UP. PLANEH.INC put ten files into HIMEM's, under
;  SEL_HANG, exactly as they lie on the disk: FIGHTER.OBJ, FIGHTER.MTL,
;  BOMBER.OBJ ... TANKER.MTL. At the hangar's first bytes, a line of eight
;  for each: where the file starts, and how long it is - nought if it was
;  not there.
;
;  WHAT THE GAME DOES WITH THEM, once, at the first frame (HINIT): lesson
;  2C's reader, in 32 bits and with all of HIMEM's to write into.
;      each MTL   newmtl NAME, then Kd r g b: a paint. Every paint goes into
;                 the hangar's colours once (HCol); two aeroplanes with the
;                 same glass share it
;      each OBJ   v x y z    a corner. Metres, as Blender writes them, become
;                            sixteenths of the game's unit - times 2.5 for
;                            units, 16 for sixteenths: times 40 - and z is
;                            turned round: the OBJ's -z is the nose, the
;                            game's +z is north
;                 usemtl N   the faces from here on are paint N
;                 f a b c..  a face, corners from ONE; -1 is the last corner
;                            read. A face of more than three is cut into a
;                            fan. a/b/c - the picture and the normal - passed
;                            over
;                 the rest   vt, vn, o, g, s, #: passed over
;      then       every triangle's normal, out of its own corners - the OBJ's
;                 vn lines are not trusted to be there - made 127 long
;  The tables it writes, in SEL_HANG:
;      HVBASE..   the corners, x y z words, sixteenths: all five types'
;      HTBASE..   the triangles, 24 bytes each - a b c (words, the type's own
;                 corners from nought); 0; the paint; the normal (three
;                 signed bytes); 0; and twelve bytes of noughts where a
;                 picture's u and v would go
;      TWORK..    one aeroplane's corners as the frame sees them
;
;  AN AEROPLANE, in HDRAW, every frame:
;    1. ITS OWN TURNS: the roll, then the pitch, then the heading - three
;       turns, multiplied once into one table of nine (HM), and every
;       corner through it
;    2. moved to where it is, then to the eye exactly as the ground is: the
;       heading, the pitch, the lens and the roll
;    3. THE LIGHT. The sun stands still in the world; the aeroplane turns.
;       So the sun is turned into the aeroplane's own frame - once, nine
;       multiplies - and each triangle's normal against it is three: the
;       stored normal never has to be turned at all
;    4. every triangle cut, if it must be, and filled, a pixel drawn only
;       where it is nearer than what is there already
;
;  THE DEPTH BUFFER IS NEVER CLEARED. It holds a double word a pixel: the
;  frame's number in the top byte, the depth under it. A pixel left from an
;  older frame has a smaller number on top, so it is always "further" than
;  anything this frame draws: one compare does both jobs. Only when the
;  byte wraps round, every 255 frames, is it cleared.
; ============================================================================

HRAW     = 128                ; the host's files start here...
HRAWEND  = 256*1024           ; ...and end before this
HVBASE   = 256*1024           ; the corners, all the types'
HVEND    = 320*1024
HTBASE   = 320*1024           ; the triangles
HTEND    = 512*1024
TWORK    = 512*1024           ; one aeroplane's corners, 32 bytes each
HMAXV    = 2048               ; the most corners in one aeroplane
NTYPE    = 5                  ; the five types, slot = type
HMAXC    = 28                 ; the most paints: four DAC registers each. It
                              ;  was 34; 232..255 are the cockpit's now
HMAXM    = 16                 ; the most materials in one MTL
TCLIPN   = 10*16              ; THE NEAR PLANE: 4 m, in sixteenths of a unit -
TCULL    = 0                  ; 0: a triangle drawn when its area is negative
HSUNX    = 115                ; THE SUN, 256 long: from the south-east, high
HSUNY    = 205
HSUNZ    = -102
HLIT1    = 11380              ; the light's steps: normal . sun, 127 * 256
HLIT2    = 22760              ;  for a face square on - a third and two thirds

; ---- the corner table, 32 bytes a corner --------------------------------------
CW_X     = 0                  ; the eye's x, y, z, in sixteenths of a unit
CW_Y     = 4
CW_Z     = 8
CW_SX    = 12                 ; the screen, in sixteenths of a pixel
CW_SY    = 16
CW_D     = 20                 ; the depth: 2^22 * TCLIPN / z
CW_CODE  = 24                 ; the outcodes
OC_NEAR  = 1                  ; behind the near plane
OC_XP    = 2                  ; past the band round the screen: x > 2z...
OC_XM    = 4                  ;  ...x < -2z
OC_YP    = 8                  ;  ...y > 2z
OC_YM    = 16                 ;  ...y < -2z
OC_EYE   = 31                 ; any of those: the triangle must be cut
OC_L     = 32                 ; on the screen's sides: left of it...
OC_R     = 64                 ;  ...right...
OC_T     = 128                ;  ...above...
OC_B     = 256                ;  ...below

; ---- the hangar's data --------------------------------------------------------
HangOn   db 0                 ; 1: the host brought the files up
HInit    db 0                 ; 1: HINIT has read them
HOK      db NTYPE dup(0)      ; 1: this type has triangles - draw it so
HNV      dd NTYPE dup(0)      ; each type's corners...
HNT      dd NTYPE dup(0)      ;  ...its triangles...
HVO      dd NTYPE dup(0)      ;  ...where its first corner is, in SEL_HANG...
HTO      dd NTYPE dup(0)      ;  ...and its first triangle
HNCol    dd 0                 ; the paints so far
HCol     rb HMAXC*3           ; each paint: red, green, blue, 0..63
HR       db 0                 ; HADDCOL's paint: red...
HG       db 0                 ;  ...green...
HB       db 0                 ;  ...blue
; the reader
HFP      dd 0                 ; where in the file it is reading...
HFE      dd 0                 ;  ...and where the file ends
HT       dd 0                 ; the type being read, or drawn
HMats    dd 0                 ; this MTL's materials so far
HMatN    rb HMAXM*16          ; their names, 15 letters and a 0
HMatC    rb HMAXM             ; their paints
HNameNow rb 16                ; usemtl's name
HCur     dd 0                 ; the paint the faces take now
HK       dd 0                 ; a face's corners so far...
HC0      dd 0                 ;  ...its first...
HCP      dd 0                 ;  ...and the last
HVx      dd 0                 ; a v line's x, y, z
HVy      dd 0
HVz      dd 0
HNw      dd 0                 ; HNUM: the whole part, 16.16...
HNf      dd 0                 ;  ...the fraction's digits...
HNs      dd 0                 ;  ...and ten to their number
HVPos    dd HVBASE            ; where the next corner goes
HTPos    dd HTBASE            ; ...and the next triangle
HLine    rb 256               ; the line being read
KV       db 'v',0             ; the words looked for
KF       db 'f',0
KUSE     db 'usemtl',0
KNEW     db 'newmtl',0
KKD      db 'Kd',0
; the aeroplane being drawn
HPX      dd 0                 ; where it is from the eye: east...
HPY      dd 0                 ;  ...up...
HPZ      dd 0                 ;  ...north, units
HYaw     dw 0                 ; its heading, pitch and roll: 256 a circle
HPit     dw 0
HRol     dw 0
HRm      rd 9                 ; the roll, the pitch, the heading, 256 = one
HPm      rd 9
HYm      rd 9
HTm      rd 9                 ; the pitch times the roll
HM       rd 9                 ; all three: the aeroplane's frame -> the world's
HSm      rd 3                 ; the sun, in the aeroplane's frame
HQX      dd 0                 ; where it is, in sixteenths
HQY      dd 0
HQZ      dd 0
HCWX      dd 0                 ; a corner in the world, from the eye
HCWY      dd 0
HCWZ      dd 0
; the filler's
TTag     dd 0                 ; the frame's number, in the top byte
TFrame   db 0
TSlot    db 20,24,28,32,36,40,44, 64,68,72,76,80,84,88
         db 96,100,104,108,112,116,120,124
         db 208,212,216,220,224,228     ; 232..255: COCKPIT.INC's
TLutNow  rb 16                ; a picture's sixteen at the triangle's light
TCol     db 0                 ; the triangle: its DAC register, flat...
TTex     db 0                 ;  ...1 if it has a picture: never, yet
TPic     dd 0
TMaskU   dd 0
TMaskV   dd 0
TCnt     dd 0                 ; pixels left in a span
TdD      dd 0                 ; the steps across: depth...
TdU      dd 0                 ;  ...u...
TdV      dd 0                 ;  ...v
TyD      dd 0                 ; ...and down
TyU      dd 0
TyV      dd 0
TArea    dd 0
TDrawn   dd 0                 ; triangles drawn, this frame
; the filler's three corners: screen x, y (16ths), D (22.8), u, v (16.16)
FX       dd 0,0,0
FY       dd 0,0,0
FD       dd 0,0,0
FU       dd 0,0,0
FV       dd 0,0,0
; a polygon in the eye's space for the cutter: x y z u v, nine corners
PN       dd 0
PA       rd 9*5
PB       rd 9*5
QN       dd 0
TYTop    dd 0
TYMid    dd 0
TYBot    dd 0
TXL      dd 0                 ; the edges, 16.16 pixels
TXR      dd 0
TSL      dd 0
TSR      dd 0
TRow     dd 0
TEnd     dd 0
TLeftLong db 0

; ============================================================================
;  HANGPAL - the paints into the DAC, four lights each, at the registers the
;  game leaves free (TSlot). RAMPS jumps here at its end. The four: 40, 60,
;  80 and 100 per cent of the paint - the shade, and three steps of sun.
; ============================================================================
HANGPAL:
        pushad
        mov  ecx,[HNCol]        ; ECX = the paints
        jecxz .out
        xor  esi,esi            ; ESI = the paint
.c:     mov  dx,3C8h
        mov  al,[TSlot+esi]
        out  dx,al              ; from its first register...
        inc  dx
        xor  ebx,ebx            ; EBX = the light, 0..3
.l:     xor  edi,edi            ; EDI = red, green, blue
.p:     lea  eax,[esi+esi*2]
        movzx eax,byte [HCol+eax+edi]   ; AL = the paint's part, 0..63
        lea  ebp,[ebx+ebx*4]    ; EBP = light * 5
        lea  ebp,[ebp*4+40]     ; EBP = 40 + light * 20: a hundredth
        imul eax,ebp            ; EAX = part * it
        push edx
        xor  edx,edx
        mov  ebp,100
        div  ebp                ; EAX = part * (40 + 20 light) / 100
        pop  edx
        out  dx,al
        inc  edi
        cmp  edi,3
        jb   .p
        inc  ebx
        cmp  ebx,4
        jb   .l
        inc  esi
        cmp  esi,ecx
        jb   .c
.out:   popad
        jmp  CKPAL              ; and the cockpit's colours: its RET is ours

; ============================================================================
;  HINIT - once: every type's MTL, then its OBJ, then its normals
;  In C:
;      for (t = 0; t < 5; t++) {
;          if (!objlen[t]) continue;              /* not on the disk */
;          mats = 0;  if (mtllen[t]) readmtl(t);
;          first corner, first triangle of t = where the tables are now;
;          cur = grey;  readobj(t);  normals(t);
;          ok[t] = triangles[t] > 0;
;      }
; ============================================================================
HINIT:  mov  byte [HInit],1
        mov  dword [HVPos],HVBASE
        mov  dword [HTPos],HTBASE
        mov  dword [HNCol],0
        xor  ebx,ebx            ; EBX = the type
.t:     mov  [HT],ebx
        mov  byte [HOK+ebx],0
        shl  ebx,4              ; 16 bytes a type in HDir: its OBJ, its MTL
        cmp  dword [fs:ebx+4],0 ; is its OBJ here?
        je   .next              ;   no: the old table flies
        mov  dword [HMats],0
        mov  eax,[fs:ebx+8]     ; EAX = where its MTL is...
        mov  ecx,[fs:ebx+12]    ; ...ECX = how long
        jecxz .nomtl
        call HREADMTL
.nomtl: mov  ebx,[HT]
        mov  eax,[HVPos]
        mov  [HVO+ebx*4],eax    ; its corners start here...
        mov  eax,[HTPos]
        mov  [HTO+ebx*4],eax    ; ...and its triangles
        mov  dword [HNV+ebx*4],0
        mov  dword [HNT+ebx*4],0
        call HDEFCOL
        mov  [HCur],eax         ; faces before any usemtl: grey
        mov  ebx,[HT]
        shl  ebx,4
        mov  eax,[fs:ebx]       ; EAX = where its OBJ is...
        mov  ecx,[fs:ebx+4]     ; ...ECX = how long
        call HREADOBJ
        call HNORMALS
        mov  ebx,[HT]
        cmp  dword [HNT+ebx*4],0
        je   .next
        mov  byte [HOK+ebx],1   ; a type of the hangar's
.next:  mov  ebx,[HT]
        inc  ebx
        cmp  ebx,NTYPE
        jb   .t
        call ZCLEAR
        call HANGPAL
        ret

;  HGETL - the next line of the file, HFP up to HFE, into HLine: CR left
;  out, a tab made a space, past 254 letters dropped. CF = 1: no more.
;  Out: ESI = the line, past the spaces at its start.
HGETL:  mov  esi,[HFP]
        cmp  esi,[HFE]
        jae  .end
        mov  edi,HLine
        xor  ecx,ecx            ; ECX = the letters kept
.c:     cmp  esi,[HFE]
        jae  .z
        mov  al,[fs:esi]        ; AL = the next letter of the file
        inc  esi
        cmp  al,10              ; LF: the end of the line
        je   .z
        cmp  al,13              ; CR: left out
        je   .c
        cmp  al,9               ; a tab: a space
        jne  .k
        mov  al,' '
.k:     cmp  ecx,254            ; room?
        jae  .c
        mov  [edi],al
        inc  edi
        inc  ecx
        jmp  .c
.z:     mov  byte [edi],0
        mov  [HFP],esi
        mov  esi,HLine
        call HSKIP
        clc
        ret
.end:   stc
        ret

;  HSKIP: ESI past the spaces.  HPAST: ESI past the rest of a word.
HSKIP:  cmp  byte [esi],' '
        jne  .out
        inc  esi
        jmp  HSKIP
.out:   ret
HPAST:  mov  al,[esi]
        cmp  al,' '
        je   .out
        test al,al
        jz   .out
        inc  esi
        jmp  HPAST
.out:   ret

;  HKEY: EDI = a word -> ZF = 1 if the line at ESI is that word and then a
;  space or its end; ESI past it. ZF = 0: ESI as it was.
HKEY:   push esi
.c:     mov  al,[edi]
        test al,al
        jz   .end
        cmp  al,[esi]
        jne  .no                ; ZF = 0
        inc  esi
        inc  edi
        jmp  .c
.end:   mov  al,[esi]
        cmp  al,' '
        je   .yes
        test al,al
        jne  .no                ; ZF = 0
.yes:   add  esp,4              ; the old ESI is not wanted back
        cmp  al,al              ; ZF = 1
        ret
.no:    pop  esi                ; POP leaves the flags alone
        ret

;  HNAME: ESI = a name -> EDI: up to 15 letters, and a 0
HNAME:  mov  ecx,15
.c:     mov  al,[esi]
        cmp  al,' '
        je   .z
        test al,al
        jz   .z
        mov  [edi],al
        inc  esi
        inc  edi
        dec  ecx
        jnz  .c
.z:     mov  byte [edi],0
        ret

;  HNUM: ESI = "-12.375" -> EAX = it in 16.16, CF = 0; no digits: CF = 1.
;  The whole part and the fraction are read as two numbers; the fraction
;  becomes sixty-five-thousand-five-hundred-and-thirty-sixths by one divide.
;  Six places are read; Blender writes six. "1e-05" is nought.
HNUM:   call HSKIP
        xor  ebx,ebx            ; BL = 1 if negative, BH = 1 once a digit
        cmp  byte [esi],'-'
        jne  .p
        mov  bl,1
        inc  esi
        jmp  .w0
.p:     cmp  byte [esi],'+'
        jne  .w0
        inc  esi
.w0:    xor  eax,eax            ; EAX = the whole part
.w:     movzx ecx,byte [esi]
        sub  ecx,'0'            ; ECX = the digit...
        cmp  ecx,9              ; ...if it is one: unsigned, so below '0' too
        ja   .dot
        cmp  eax,3275           ; past 32 km: the rest of the digits
        ja   .wn                ;  dropped - 16.16 holds no more
        imul eax,10             ; one place to the left
        add  eax,ecx            ; and the digit
.wn:    mov  bh,1
        inc  esi
        jmp  .w
.dot:   shl  eax,16             ; the whole part, 16.16
        mov  [HNw],eax
        mov  dword [HNf],0
        mov  dword [HNs],1
        cmp  byte [esi],'.'
        jne  .make
        inc  esi
.f:     movzx ecx,byte [esi]
        sub  ecx,'0'
        cmp  ecx,9
        ja   .make
        mov  bh,1
        inc  esi
        cmp  dword [HNs],1000000    ; six places: the rest passed over
        jae  .f
        mov  eax,[HNf]
        imul eax,10
        add  eax,ecx            ; the fraction's digits, as a number
        mov  [HNf],eax
        mov  eax,[HNs]
        imul eax,10             ; and ten to their count
        mov  [HNs],eax
        jmp  .f
.make:  test bh,bh
        jz   .none
        mov  eax,[HNf]
        xor  edx,edx
        shld edx,eax,16
        shl  eax,16             ; EDX:EAX = the digits * 65536
        div  dword [HNs]        ; EAX = the fraction, 16.16: below 65536
        add  eax,[HNw]
        cmp  byte [esi],'e'     ; an exponent?
        je   .ex
        cmp  byte [esi],'E'
        jne  .sg
.ex:    cmp  byte [esi+1],'-'   ; e-something: tiny
        jne  .sg
        xor  eax,eax
.sg:    test bl,bl
        jz   .pos
        neg  eax
.pos:   call HPAST
        clc
        ret
.none:  stc
        ret

;  HINT: ESI = "-12" -> EAX = it, CF = 0; no digits: CF = 1. ESI stops at
;  the first letter that is not a digit - a '/' of a face's corner.
HINT:   call HSKIP
        xor  ebx,ebx            ; BL = 1 if negative, BH = 1 once a digit
        cmp  byte [esi],'-'
        jne  .w0
        mov  bl,1
        inc  esi
.w0:    xor  eax,eax
.w:     movzx ecx,byte [esi]
        sub  ecx,'0'
        cmp  ecx,9
        ja   .e
        cmp  eax,1000000        ; no aeroplane has a million corners
        jae  .wn
        imul eax,10
        add  eax,ecx
.wn:    mov  bh,1
        inc  esi
        jmp  .w
.e:     test bh,bh
        jz   .none
        test bl,bl
        jz   .ok
        neg  eax
.ok:    clc
        ret
.none:  stc
        ret

;  HFIX40: EAX = metres, 16.16 -> EAX = sixteenths of a unit: * 2.5 * 16,
;  rounded, and no further than 32000 either side
HFIX40: mov  ecx,40
        imul ecx                ; EDX:EAX = metres * 40, still 16.16
        add  eax,32768          ; a half, to round
        adc  edx,0
        shrd eax,edx,16         ; EAX = it, whole
        cmp  eax,32000
        jle  .a
        mov  eax,32000
.a:     cmp  eax,-32000
        jge  .b
        mov  eax,-32000
.b:     ret

;  H63: EAX = 0..1 in 16.16 -> EAX = 0..63, the DAC's
H63:    test eax,eax
        jns  .p
        xor  eax,eax
.p:     cmp  eax,65536
        jbe  .q
        mov  eax,65536
.q:     imul eax,63
        add  eax,32768
        shr  eax,16
        ret

;  HADDCOL: HR, HG, HB -> EAX = its paint, the one there already if the
;  same, else a new one (the last, if all 34 are taken)
HADDCOL:
        xor  ebx,ebx
.f:     cmp  ebx,[HNCol]
        jae  .new
        lea  edi,[ebx+ebx*2]
        mov  al,[HCol+edi]
        cmp  al,[HR]
        jne  .n
        mov  al,[HCol+edi+1]
        cmp  al,[HG]
        jne  .n
        mov  al,[HCol+edi+2]
        cmp  al,[HB]
        jne  .n
        mov  eax,ebx            ; there already
        ret
.n:     inc  ebx
        jmp  .f
.new:   cmp  ebx,HMAXC
        jb   .add
        lea  eax,[ebx-1]        ; all taken: the last
        ret
.add:   lea  edi,[ebx+ebx*2]
        mov  al,[HR]
        mov  [HCol+edi],al
        mov  al,[HG]
        mov  [HCol+edi+1],al
        mov  al,[HB]
        mov  [HCol+edi+2],al
        inc  dword [HNCol]
        mov  eax,ebx
        ret

;  HDEFCOL: EAX = grey, the paint of a face that names none
HDEFCOL:
        mov  byte [HR],40
        mov  byte [HG],40
        mov  byte [HB],42
        jmp  HADDCOL

; ============================================================================
;  HREADMTL - EAX = where the MTL is, ECX = how long
;  In C:
;      for each line:
;          "newmtl N":  names[mats] = N;  paint[mats++] = grey;
;          "Kd r g b":  paint[mats-1] = addcol(r*63, g*63, b*63);
; ============================================================================
HREADMTL:
        mov  [HFP],eax
        add  eax,ecx
        mov  [HFE],eax
.l:     call HGETL              ; ESI = the next line
        jc   .out
        mov  edi,KNEW
        call HKEY               ; newmtl?
        jne  .kd
        cmp  dword [HMats],HMAXM    ; room for another?
        jae  .l
        call HSKIP
        mov  edi,[HMats]
        shl  edi,4
        add  edi,HMatN          ; EDI = its name's room
        call HNAME
        call HDEFCOL
        mov  ebx,[HMats]
        mov  [HMatC+ebx],al     ; grey, until its Kd
        inc  dword [HMats]
        jmp  .l
.kd:    mov  edi,KKD
        call HKEY               ; Kd?
        jne  .l
        cmp  dword [HMats],0    ; a Kd before any newmtl: nobody's
        je   .l
        call HNUM               ; red
        jc   .l
        call H63
        mov  [HR],al
        call HNUM               ; green
        jc   .l
        call H63
        mov  [HG],al
        call HNUM               ; blue
        jc   .l
        call H63
        mov  [HB],al
        call HADDCOL            ; EAX = the paint
        mov  ebx,[HMats]
        mov  [HMatC+ebx-1],al   ; the last newmtl's
        jmp  .l
.out:   ret

; ============================================================================
;  HREADOBJ - EAX = where the OBJ is, ECX = how long; HT = the type
;  In C:
;      for each line:
;          "v x y z":   corner[nv++] = (x*40, y*40, -z*40);
;          "usemtl N":  cur = the paint of material N, or grey;
;          "f a b c ...": for each corner k: i = k > 0 ? k-1 : nv+k;
;                         if (i not in 0..nv-1) drop the rest;
;                         the first is c0; from the third on,
;                         triangle(c0, the last, i);
; ============================================================================
HREADOBJ:
        mov  [HFP],eax
        add  eax,ecx
        mov  [HFE],eax
.l:     call HGETL
        jc   .out
        mov  edi,KV
        call HKEY
        je   .v
        mov  edi,KF
        call HKEY
        je   .f
        mov  edi,KUSE
        call HKEY
        je   .u
        jmp  .l                 ; anything else: passed over
.v:     call HNUM               ; x
        jc   .l
        call HFIX40
        mov  [HVx],eax
        call HNUM               ; y
        jc   .l
        call HFIX40
        mov  [HVy],eax
        call HNUM               ; z
        jc   .l
        call HFIX40
        neg  eax                ; the OBJ's z comes towards you: the game's is north
        mov  [HVz],eax
        mov  ebx,[HT]
        cmp  dword [HNV+ebx*4],HMAXV    ; room in the corner table?
        jae  .l
        mov  edi,[HVPos]
        cmp  edi,HVEND-6        ; and in the hangar?
        ja   .l
        mov  eax,[HVx]
        mov  [fs:edi],ax
        mov  eax,[HVy]
        mov  [fs:edi+2],ax
        mov  eax,[HVz]
        mov  [fs:edi+4],ax
        add  dword [HVPos],6
        inc  dword [HNV+ebx*4]
        jmp  .l
.u:     call HSKIP
        mov  edi,HNameNow
        call HNAME
        call HFINDMAT
        mov  [HCur],eax
        jmp  .l
.f:     mov  dword [HK],0       ; no corners yet
.fc:    call HINT               ; EAX = the next corner's number
        jc   .l                 ; none: the face is done
        mov  ebx,[HT]
        mov  ecx,[HNV+ebx*4]    ; ECX = the corners read so far
        test eax,eax
        jz   .l                 ; nought names nothing: the rest dropped
        jns  .fp
        add  eax,ecx            ; -1 is the last corner read
        jmp  .fr
.fp:    dec  eax                ; from one in the file, nought in the table
.fr:    cmp  eax,ecx            ; unsigned: below nought is huge
        jae  .l                 ; no such corner: the rest dropped
        push eax
        call HPAST              ; past /vt/vn
        pop  eax
        mov  ecx,[HK]
        inc  dword [HK]
        test ecx,ecx
        jnz  .f1
        mov  [HC0],eax          ; the first
        jmp  .fc
.f1:    cmp  ecx,1
        jne  .f2
        mov  [HCP],eax          ; the second
        jmp  .fc
.f2:    push eax
        call HTRI               ; the fan: first, last, this
        pop  eax
        mov  [HCP],eax
        jmp  .fc
.out:   ret

;  HTRI: HC0, HCP, EAX = the corners -> a triangle of paint HCur
HTRI:   mov  edi,[HTPos]
        cmp  edi,HTEND-24       ; room?
        ja   .no
        mov  ebx,[HC0]
        mov  [fs:edi],bx
        mov  ebx,[HCP]
        mov  [fs:edi+2],bx
        mov  [fs:edi+4],ax
        mov  byte [fs:edi+6],0  ; a plain paint
        mov  ebx,[HCur]
        mov  [fs:edi+7],bl
        xor  ebx,ebx
        mov  [fs:edi+8],ebx     ; the normal, made later
        mov  [fs:edi+12],ebx    ; no picture
        mov  [fs:edi+16],ebx
        mov  [fs:edi+20],ebx
        add  dword [HTPos],24
        mov  ebx,[HT]
        inc  dword [HNT+ebx*4]
.no:    ret

;  HFINDMAT: HNameNow -> EAX = its paint; a name the MTL did not have: grey
HFINDMAT:
        xor  ebx,ebx
.m:     cmp  ebx,[HMats]
        jae  .def
        mov  esi,ebx
        shl  esi,4
        add  esi,HMatN
        mov  edi,HNameNow
.c:     mov  al,[esi]
        cmp  al,[edi]
        jne  .n
        test al,al
        jz   .yes
        inc  esi
        inc  edi
        jmp  .c
.n:     inc  ebx
        jmp  .m
.yes:   movzx eax,byte [HMatC+ebx]
        ret
.def:   jmp  HDEFCOL

; ============================================================================
;  HNORMALS - every triangle of type HT: which way it faces, 127 long.
;  u = B - A, v = C - A. Their cross product is square to both - the face's
;  normal. The OBJ goes round its faces anticlockwise seen from outside;
;  turning its z round turned that, so OUTSIDE is v x u here, not u x v.
;      n = (vy uz - vz uy,  vz ux - vx uz,  vx uy - vy ux)
;  then halved until it fits in fifteen bits, and n * 127 / |n|.
; ============================================================================
HNORMALS:
        mov  ebx,[HT]
        mov  ecx,[HNT+ebx*4]
        test ecx,ecx
        jz   .out
        mov  esi,[HTO+ebx*4]
.t:     push ecx
        mov  ebx,[HT]
        mov  ebp,[HVO+ebx*4]    ; EBP = the type's corners
        movzx eax,word [fs:esi]
        lea  eax,[eax+eax*2]
        lea  edi,[ebp+eax*2]    ; EDI = A
        movzx eax,word [fs:esi+2]
        lea  eax,[eax+eax*2]
        lea  ebx,[ebp+eax*2]    ; EBX = B
        movzx eax,word [fs:esi+4]
        lea  eax,[eax+eax*2]
        lea  ecx,[ebp+eax*2]    ; ECX = C
        xor  edx,edx            ; EDX = x, y, z: 0, 2, 4
.uv:    movsx eax,word [fs:ebx+edx] ; EAX = B's x, y or z, sixteenths
        movsx ebp,word [fs:edi+edx] ; EBP = A's
        sub  eax,ebp            ; EAX = B - A: the edge from A to B
        mov  [HU+edx*2],eax     ; u = B - A
        movsx eax,word [fs:ecx+edx] ; EAX = C's
        sub  eax,ebp            ; EAX = C - A: the edge from A to C
        mov  [HVv+edx*2],eax    ; v = C - A
        add  edx,2
        cmp  edx,6
        jb   .uv
.sm:    xor  ebx,ebx            ; EBX = the biggest of the six, unsigned
        xor  ecx,ecx
.sx:    mov  eax,[HU+ecx*4]     ; (HU and HVv lie one after the other)
        cdq                     ; EDX = its sign: 0, or all ones
        xor  eax,edx            ; all ones: every bit turned...
        sub  eax,edx            ;  ...and one more: EAX = |it|
        cmp  eax,ebx
        jbe  .sn
        mov  ebx,eax
.sn:    inc  ecx
        cmp  ecx,6
        jb   .sx
        cmp  ebx,16384          ; small enough that the products fit?
        jb   .cr
        xor  ecx,ecx            ; no: all six halved - a huge aeroplane
.sh:    sar  dword [HU+ecx*4],1 ; /2, the sign kept: the same direction
        inc  ecx
        cmp  ecx,6
        jb   .sh
        jmp  .sm
.cr:    mov  eax,[HVv+4]        ; ---- THE CROSS PRODUCT: under 2^14
        imul eax,[HU+8]         ; EAX = vy * uz    each, so a product is
        mov  edx,[HVv+8]        ;  under 2^28 and two of them fit
        imul edx,[HU+4]         ; EDX = vz * uy
        sub  eax,edx            ; EAX = vy uz - vz uy
        mov  [HN],eax           ; nx = it
        mov  eax,[HVv+8]
        imul eax,[HU]           ; EAX = vz * ux
        mov  edx,[HVv]
        imul edx,[HU+8]         ; EDX = vx * uz
        sub  eax,edx            ; EAX = vz ux - vx uz
        mov  [HN+4],eax         ; ny = it
        mov  eax,[HVv]
        imul eax,[HU+4]         ; EAX = vx * uy
        mov  edx,[HVv+4]
        imul edx,[HU]           ; EDX = vy * ux
        sub  eax,edx            ; EAX = vx uy - vy ux
        mov  [HN+8],eax         ; nz = it
.fit:   xor  ebx,ebx            ; EBX = the biggest of the three, unsigned
        xor  ecx,ecx            ; ECX = which
.mx:    mov  eax,[HN+ecx*4]
        cdq                     ; EDX = its sign
        xor  eax,edx
        sub  eax,edx            ; EAX = |it|
        cmp  eax,ebx
        jbe  .mn
        mov  ebx,eax
.mn:    inc  ecx
        cmp  ecx,3
        jb   .mx
        cmp  ebx,16384          ; fits in fifteen bits?
        jb   .len
        sar  dword [HN],1       ; no: all three halved
        sar  dword [HN+4],1
        sar  dword [HN+8],1
        jmp  .fit
.len:   test ebx,ebx            ; no length at all: a sliver, left as nought
        jz   .nx
        mov  eax,[HN]
        imul eax,eax            ; EAX = nx squared: under 2^28
        mov  ecx,eax
        mov  eax,[HN+4]
        imul eax,eax            ; ny squared
        add  ecx,eax            ; ECX = nx^2 + ny^2
        mov  eax,[HN+8]
        imul eax,eax            ; nz squared
        add  eax,ecx            ; EAX = |n| squared, under 2^30
        call HSQRT              ; EAX = |n|
        mov  ecx,eax            ; ECX = |n|: the divisor, never nought here
        xor  ebx,ebx
.nb:    mov  eax,[HN+ebx*4]
        imul eax,127            ; EAX = it * 127: under 2^21
        cdq                     ; EDX:EAX = it, signed, for IDIV
        idiv ecx                ; EAX = it * 127 / |n|: -127..127, a byte
        mov  [fs:esi+8+ebx],al
        inc  ebx
        cmp  ebx,3
        jb   .nb
.nx:    pop  ecx
        add  esi,24
        dec  ecx
        jnz  .t
.out:   ret
HU       rd 3                 ; B - A
HVv      rd 3                 ; C - A
HN       rd 3                 ; the normal

;  HSQRT: EAX -> EAX = its square root, a bit at a time - the way a root is
;  taken on paper, in binary: try each bit of the answer, from the top, and
;  keep it if its square still fits. No divide, no multiply: shifts and
;  subtracts, sixteen rounds at most.
HSQRT:  push ebx
        push ecx
        push edx
        mov  ecx,eax            ; ECX = what is left of n
        xor  eax,eax            ; EAX = the root so far
        mov  ebx,40000000h      ; EBX = the bit: a power of four, 2^30
.b:     cmp  ebx,ecx            ; above what is left?
        jbe  .l
        shr  ebx,2              ; /4: the next power of four down
        jnz  .b
.l:     test ebx,ebx
        jz   .out
        lea  edx,[eax+ebx]      ; EDX = the root so far + the bit: the try
        cmp  ecx,edx            ; does it fit?
        jb   .s
        sub  ecx,edx            ; yes: take it away...
        shr  eax,1              ; ...the root one place down...
        add  eax,ebx            ; ...and the bit kept in it
        jmp  .nx
.s:     shr  eax,1              ; no: the root one place down, the bit nought
.nx:    shr  ebx,2              ; the next bit, two places down
        jmp  .l
.out:   pop  edx
        pop  ecx
        pop  ebx
        ret

;  The depth buffer to nought: 640 x 480 double words.
ZCLEAR: push es
        mov  ax,SEL_ZB
        mov  es,ax
        xor  edi,edi
        xor  eax,eax
        mov  ecx,SCRW*SCRH
        rep  stosd
        pop  es
        ret

; ============================================================================
;  HANGBEGIN - once a frame, before anything is drawn: the files read the
;  first time, and the frame's number for the depths (the depths cleared
;  when it wraps round)
; ============================================================================
HANGBEGIN:
        cmp  byte [HangOn],0
        je   .ret
        pushad
        push fs
        mov  ax,SEL_HANG
        mov  fs,ax
        cmp  byte [HInit],0
        jne  .go
        call HINIT
        call CKINIT             ; the cockpit's skin, read once too
.go:    mov  dword [TDrawn],0
        inc  byte [TFrame]
        jnz  .tag
        call ZCLEAR             ; round again: the old numbers would win
        mov  byte [TFrame],1
.tag:   movzx eax,byte [TFrame]
        shl  eax,24
        mov  [TTag],eax
        pop  fs
        popad
.ret:   ret

; ============================================================================
;  HDRAW - one aeroplane: type EBX, at HPX/HPY/HPZ from the eye, turned by
;  HYaw, HPit and HRol
; ============================================================================
HDRAW:  cmp  byte [HInit],0
        je   .ret
        pushad
        push es
        push fs
        push gs
        push word [savesp]      ; the ground's: TFACE sets its own
        mov  ax,SEL_HANG
        mov  fs,ax
        mov  ax,SEL_WB
        mov  es,ax
        mov  ax,SEL_ZB
        mov  gs,ax
        mov  [HT],ebx
        call HMATRIX
        call HCORNERS
        call HTRIS
        pop  word [savesp]
        pop  gs
        pop  fs
        pop  es
        popad
.ret:   ret

;  HSC: AX = an angle -> EAX = its sine * 256, EDX = its cosine * 256
HSC:    push ebx
        push ecx
        push esi
        push eax
        call SINQ               ; AX = sin * 256
        movsx edx,ax
        pop  eax
        push edx
        add  ax,64              ; a quarter on
        call SINQ               ; AX = cos * 256
        movsx edx,ax
        pop  eax
        pop  esi
        pop  ecx
        pop  ebx
        ret

;  HMATRIX - the aeroplane's three turns, one table of nine, and the sun in
;  its frame. Columns are x (the right wing), y (up), z (the nose).
;      roll  R = | cr  sr  0 |   the right wing down for a roll to the right
;                |-sr  cr  0 |
;                |  0   0  1 |
;      pitch P = |  1   0   0 |  the nose up
;                |  0  cp  sp |
;                |  0 -sp  cp |
;      heading Y = | cy  0  sy |  the nose to the east at a quarter
;                  |  0  1   0 |
;                  |-sy  0  cy |
;      M = Y P R: a corner is rolled first, then pitched, then turned
;  The sun in the aeroplane's frame is M's columns against the world's sun:
;  M turned over, because M only turns.
HMATRIX:
        mov  ax,[HRol]
        call HSC                ; EAX = sin, EDX = cos
        mov  [HRm],edx
        mov  [HRm+4],eax
        mov  dword [HRm+8],0
        neg  eax                ; EAX = -sin
        mov  [HRm+12],eax
        mov  [HRm+16],edx
        mov  dword [HRm+20],0
        mov  dword [HRm+24],0
        mov  dword [HRm+28],0
        mov  dword [HRm+32],256
        mov  ax,[HPit]
        call HSC
        mov  dword [HPm],256
        mov  dword [HPm+4],0
        mov  dword [HPm+8],0
        mov  dword [HPm+12],0
        mov  [HPm+16],edx
        mov  [HPm+20],eax
        mov  dword [HPm+24],0
        neg  eax                ; EAX = -sin
        mov  [HPm+28],eax
        mov  [HPm+32],edx
        mov  ax,[HYaw]
        call HSC
        mov  [HYm],edx
        mov  dword [HYm+4],0
        mov  [HYm+8],eax
        mov  dword [HYm+12],0
        mov  dword [HYm+16],256
        mov  dword [HYm+20],0
        neg  eax                ; EAX = -sin
        mov  [HYm+24],eax
        mov  dword [HYm+28],0
        mov  [HYm+32],edx
        mov  esi,HPm
        mov  edi,HRm
        mov  ebx,HTm
        call HMMUL               ; HTm = P R
        mov  esi,HYm
        mov  edi,HTm
        mov  ebx,HM
        call HMMUL               ; HM = Y P R
        ; the sun: s[j] = (M[0][j] SX + M[1][j] SY + M[2][j] SZ) / 256
        xor  ecx,ecx            ; ECX = j * 4
.s:     mov  eax,[HM+ecx]       ; EAX = M[0][j], 256 = one
        imul eax,HSUNX          ; * the sun's x, 256 long
        mov  edx,[HM+ecx+12]
        imul edx,HSUNY          ; M[1][j] * the sun's y
        add  eax,edx
        mov  edx,[HM+ecx+24]
        imul edx,HSUNZ          ; M[2][j] * the sun's z
        add  eax,edx            ; EAX = the column against the sun: 256*256
        sar  eax,8              ; /256: the sun's j, 256 long, in its frame
        mov  [HSm+ecx],eax
        add  ecx,4
        cmp  ecx,12
        jb   .s
        ret

;  HMMUL: EBX = ESI times EDI, three by three, 256 = one
HMMUL:   push ebp
        xor  ebp,ebp            ; EBP = the row, * 12
.i:     xor  ecx,ecx            ; ECX = the column, * 4
.j:     mov  eax,[esi+ebp]
        imul eax,[edi+ecx]      ; a[i][0] * b[0][j]: 256*256 = one
        mov  edx,[esi+ebp+4]
        imul edx,[edi+ecx+12]   ; a[i][1] * b[1][j]
        add  eax,edx
        mov  edx,[esi+ebp+8]
        imul edx,[edi+ecx+24]   ; a[i][2] * b[2][j]
        add  eax,edx            ; the row against the column...
        sar  eax,8              ; ...back to 256 = one
        lea  edx,[ebx+ebp]
        mov  [edx+ecx],eax
        add  ecx,4
        cmp  ecx,12
        jb   .j
        add  ebp,12
        cmp  ebp,36
        jb   .i
        pop  ebp
        ret

;  HCORNERS - the aeroplane's corners: turned by HM, moved to where it is,
;  then to the eye - the heading, then the pitch - into the table at TWORK.
HCORNERS:
        mov  eax,[HPX]
        shl  eax,4              ; *16: units into sixteenths
        mov  [HQX],eax          ; where it is, in sixteenths
        mov  eax,[HPY]
        shl  eax,4              ; *16
        mov  [HQY],eax
        mov  eax,[HPZ]
        shl  eax,4              ; *16
        mov  [HQZ],eax
        mov  ebx,[HT]
        mov  ecx,[HNV+ebx*4]    ; ECX = its corners
        mov  esi,[HVO+ebx*4]    ; ESI = the first
        mov  edi,TWORK
.v:     push ecx
        movsx ebx,word [fs:esi]     ; x
        movsx ecx,word [fs:esi+2]   ; y
        movsx edx,word [fs:esi+4]   ; z
        mov  eax,[HM]           ; ---- ITS OWN TURNS: one row of M a part,
        imul eax,ebx            ; M[0] * x    nine multiplies the corner
        mov  ebp,[HM+4]
        imul ebp,ecx            ; M[1] * y
        add  eax,ebp
        mov  ebp,[HM+8]
        imul ebp,edx            ; M[2] * z
        add  eax,ebp            ; EAX = x', 256 times too big
        sar  eax,8              ; /256: sixteenths
        add  eax,[HQX]          ; + where it is
        mov  [HCWX],eax          ; HCWX = east of the eye
        mov  eax,[HM+12]
        imul eax,ebx            ; M[3] * x
        mov  ebp,[HM+16]
        imul ebp,ecx            ; M[4] * y
        add  eax,ebp
        mov  ebp,[HM+20]
        imul ebp,edx            ; M[5] * z
        add  eax,ebp            ; EAX = y' * 256
        sar  eax,8              ; /256
        add  eax,[HQY]          ; + where it is
        mov  [HCWY],eax          ; HCWY = above it
        mov  eax,[HM+24]
        imul eax,ebx            ; M[6] * x
        mov  ebp,[HM+28]
        imul ebp,ecx            ; M[7] * y
        add  eax,ebp
        mov  ebp,[HM+32]
        imul ebp,edx            ; M[8] * z
        add  eax,ebp            ; EAX = z' * 256
        sar  eax,8              ; /256
        add  eax,[HQZ]          ; + where it is
        mov  [HCWZ],eax          ; HCWZ = north of it
        mov  ebx,[HCWX]
        mov  ecx,[HCWZ]
        mov  ebp,[HCWY]
        ; the heading
        movsx eax,word [hcos]
        imul eax,ebx            ; wx * hcos
        movsx edx,word [hsin]
        imul edx,ecx            ; wz * hsin
        sub  eax,edx            ; EAX = wx cos - wz sin, * 256
        sar  eax,8              ; EAX = ex
        mov  [fs:edi+CW_X],eax
        movsx eax,word [hsin]
        imul eax,ebx            ; wx * hsin
        movsx edx,word [hcos]
        imul edx,ecx            ; wz * hcos
        add  eax,edx            ; EAX = wx sin + wz cos, * 256
        sar  eax,8              ; EAX = z1
        mov  ecx,eax
        ; the pitch
        movsx eax,word [pcos]
        imul eax,ebp            ; wy * pcos
        movsx edx,word [psin]
        imul edx,ecx            ; z1 * psin
        sub  eax,edx            ; EAX = wy cos - z1 sin, * 256
        sar  eax,8              ; EAX = ey
        mov  [fs:edi+CW_Y],eax
        mov  ebx,eax
        movsx eax,word [psin]
        imul eax,ebp            ; wy * psin
        movsx edx,word [pcos]
        imul edx,ecx            ; z1 * pcos
        add  eax,edx            ; EAX = wy sin + z1 cos, * 256
        sar  eax,8              ; EAX = ez
        mov  [fs:edi+CW_Z],eax
        mov  ecx,eax
        ; the outcodes in the eye's space
        xor  ebp,ebp
        cmp  ecx,TCLIPN
        jge  .c1
        or   ebp,OC_NEAR
.c1:    mov  eax,[fs:edi+CW_X]
        lea  edx,[ecx+ecx]      ; EDX = 2z
        cmp  eax,edx
        jle  .c2
        or   ebp,OC_XP
.c2:    neg  edx
        cmp  eax,edx
        jge  .c3
        or   ebp,OC_XM
.c3:    neg  edx
        cmp  ebx,edx
        jle  .c4
        or   ebp,OC_YP
.c4:    neg  edx
        cmp  ebx,edx
        jge  .c5
        or   ebp,OC_YM
.c5:    test ebp,OC_EYE         ; outside the band: it will be cut, and its
        jnz  .done              ;  screen place could overflow - none
        push ebp
        mov  eax,[fs:edi+CW_X]
        call TPROJ              ; ECX = z -> EAX = sx, EBX = sy, EDX = D
        pop  ebp
        mov  [fs:edi+CW_SX],eax
        mov  [fs:edi+CW_SY],ebx
        mov  [fs:edi+CW_D],edx
        cmp  eax,0
        jge  .s1
        or   ebp,OC_L
.s1:    cmp  eax,SCRW*16
        jl   .s2
        or   ebp,OC_R
.s2:    cmp  ebx,0
        jge  .s3
        or   ebp,OC_T
.s3:    cmp  ebx,SCRH*16
        jl   .done
        or   ebp,OC_B
.done:  mov  [fs:edi+CW_CODE],ebp
        add  esi,6
        add  edi,32
        pop  ecx
        dec  ecx
        jnz  .v
        ret

; ============================================================================
;  HTRIS - the aeroplane's triangles: lit, cut if they must be, filled
; ============================================================================
HTRIS:  mov  byte [TTex],0
        mov  ebx,[HT]
        mov  ecx,[HNT+ebx*4]    ; ECX = its triangles
        mov  esi,[HTO+ebx*4]    ; ESI = the first
.t:     push ecx
        push esi
        movzx eax,word [fs:esi]
        shl  eax,5
        add  eax,TWORK          ; EAX = corner a's line
        movzx ebx,word [fs:esi+2]
        shl  ebx,5
        add  ebx,TWORK
        movzx ecx,word [fs:esi+4]
        shl  ecx,5
        add  ecx,TWORK
        mov  edx,[fs:eax+CW_CODE]
        and  edx,[fs:ebx+CW_CODE]
        and  edx,[fs:ecx+CW_CODE]
        jnz  .next              ; all three past one side: gone
        ; ITS LIGHT: the normal against the sun, both in the aeroplane's frame
        movsx edx,byte [fs:esi+8]
        imul edx,[HSm]          ; nx * sx
        movsx edi,byte [fs:esi+9]
        imul edi,[HSm+4]        ; ny * sy
        add  edx,edi
        movsx edi,byte [fs:esi+10]
        imul edi,[HSm+8]        ; nz * sz
        add  edx,edi            ; EDX = n . s: 127 * 256 square on to the sun
        xor  edi,edi            ; EDI = the light: in its own shade, 0
        cmp  edx,0
        jle  .lit
        inc  edi                ; 1: the sun only grazing it
        cmp  edx,HLIT1
        jl   .lit
        inc  edi                ; 2
        cmp  edx,HLIT2
        jl   .lit
        inc  edi                ; 3: the sun full on it
.lit:   movzx edx,byte [fs:esi+7]   ; EDX = its paint
        cmp  edx,HMAXC
        jb   .pc
        mov  edx,HMAXC-1
.pc:    mov  dl,[TSlot+edx]     ; DL = the paint's first register...
        add  edx,edi            ; ...and the light's
        mov  [TCol],dl
        mov  edx,[fs:eax+CW_CODE]
        or   edx,[fs:ebx+CW_CODE]
        or   edx,[fs:ecx+CW_CODE]
        test edx,OC_EYE
        jnz  .cut
        push esi                ; all in front and inside the band: straight on
        mov  edi,eax
        xor  ebp,ebp
        call TPUT
        mov  edi,ebx
        mov  ebp,1
        call TPUT
        mov  edi,ecx
        mov  ebp,2
        call TPUT
        pop  esi
        call TFACE
        jmp  .next
.cut:   call TCUT
.next:  pop  esi
        pop  ecx
        add  esi,24
        dec  ecx
        jnz  .t
        ret

;  TPROJ: EAX = x, EBX = y, ECX = z (sixteenths, z >= TCLIPN) ->
;  EAX = sx, EBX = sy (sixteenths of a pixel, turned by the roll), EDX = D.
TPROJ:  push esi
        push edi
        mov  esi,eax
        mov  edi,ebx
        cmp  ecx,TCLIPN
        jge  .z
        mov  ecx,TCLIPN
.z:     mov  eax,28000000h      ; 2^22 * 160: D = this / z, 2^22 at most
        xor  edx,edx
        div  ecx                ; EAX = D, 22 bits at most
        push eax
        imul eax,11
        shr  eax,4              ; EAX = r = D * 11/16 = 16 * FOCAL * 65536 / z:
                                ;  sixteenths of a pixel from sixteenths
        mov  ecx,eax
        mov  eax,esi
        imul ecx                ; EDX:EAX = x * r
        shrd eax,edx,16
        mov  esi,eax            ; ESI = x * FOCAL / z: from the middle, 16ths
        mov  eax,edi
        imul ecx
        shrd eax,edx,16
        neg  eax
        mov  edi,eax            ; EDI = -y * FOCAL / z: down from the horizon
        ; the roll: x' = dx cos - dy sin, y' = dx sin + dy cos
        movsx eax,word [rcos]
        imul eax,esi
        movsx edx,word [rsin]
        imul edx,edi
        sub  eax,edx
        sar  eax,8
        add  eax,SCRCX*16
        push eax
        movsx eax,word [rsin]
        imul eax,esi
        movsx edx,word [rcos]
        imul edx,edi
        add  eax,edx
        sar  eax,8
        movsx ebx,word [horiz]
        shl  ebx,4
        add  ebx,eax
        pop  eax
        pop  edx
        pop  edi
        pop  esi
        ret


;  TPUT: EDI = a corner's line, EBP = which of the three, ESI = the
;  triangle in the file -> FX..FV[EBP] from the table and the file.
TPUT:   mov  edx,[fs:edi+CW_SX]
        mov  [FX+ebp*4],edx
        mov  edx,[fs:edi+CW_SY]
        mov  [FY+ebp*4],edx
        mov  edx,[fs:edi+CW_D]
        shl  edx,8              ; D in 22.8
        mov  [FD+ebp*4],edx
        movsx edx,word [fs:esi+12+ebp*4]
        shl  edx,12             ; sixteenths of a texel -> 16.16
        mov  [FU+ebp*4],edx
        movsx edx,word [fs:esi+14+ebp*4]
        shl  edx,12
        mov  [FV+ebp*4],edx
        ret

; ============================================================================
;  TCUT - a triangle that crosses the near plane or the band round the
;  screen: cut in the eye's space, a plane at a time (Sutherland and
;  Hodgman's walk round the polygon), then every piece to the filler.
;  In: EAX, EBX, ECX = the three corners' lines; ESI = the triangle.
; ============================================================================
TCUT:   mov  edi,PA
        push ecx
        push ebx
        mov  ebx,eax
        xor  ebp,ebp
        call .load
        pop  ebx
        mov  ebp,1
        push ebx
        call .load
        pop  ebx
        pop  ecx
        mov  ebx,ecx
        mov  ebp,2
        call .load
        mov  dword [PN],3
        xor  ebp,ebp            ; EBP = the plane, 0..4
.pl:    push ebp
        call TCLIP              ; PA -> PB, against plane EBP
        pop  ebp
        cmp  dword [QN],3
        jb   .gone
        ; PB -> PA
        mov  ecx,[QN]
        mov  [PN],ecx
        lea  ecx,[ecx+ecx*4]
        push esi
        mov  esi,PB
        mov  edi,PA
.cp:    mov  eax,[esi]
        mov  [edi],eax
        add  esi,4
        add  edi,4
        dec  ecx
        jnz  .cp
        pop  esi
        inc  ebp
        cmp  ebp,5
        jb   .pl
        ; project every corner, and fan the polygon into triangles
        mov  ecx,[PN]
        xor  edi,edi
.pr:    push ecx
        mov  eax,[PA+edi+0]
        mov  ebx,[PA+edi+4]
        mov  ecx,[PA+edi+8]
        call TPROJ
        mov  [PA+edi+0],eax     ; x, y, z become sx, sy, D in place
        mov  [PA+edi+4],ebx
        shl  edx,8
        mov  [PA+edi+8],edx
        add  edi,20
        pop  ecx
        dec  ecx
        jnz  .pr
        mov  ebx,1
.fan:   mov  eax,ebx
        inc  eax
        cmp  eax,[PN]
        jae  .gone
        push ebx
        xor  ecx,ecx
        mov  ebp,0
        call .give
        mov  ecx,ebx
        mov  ebp,1
        call .give
        lea  ecx,[ebx+1]
        mov  ebp,2
        call .give
        call TFACE
        pop  ebx
        inc  ebx
        jmp  .fan
.gone:  ret
;  .load: EBX = a corner's line, EBP = which -> PA[EBP]: x y z u v
.load:  lea  edi,[ebp+ebp*4]
        lea  edi,[PA+edi*4]
        mov  eax,[fs:ebx+CW_X]
        mov  [edi],eax
        mov  eax,[fs:ebx+CW_Y]
        mov  [edi+4],eax
        mov  eax,[fs:ebx+CW_Z]
        mov  [edi+8],eax
        movsx eax,word [fs:esi+12+ebp*4]
        shl  eax,12
        mov  [edi+12],eax
        movsx eax,word [fs:esi+14+ebp*4]
        shl  eax,12
        mov  [edi+16],eax
        ret
;  .give: ECX = a polygon corner -> the filler's corner EBP
.give:  lea  eax,[ecx+ecx*4]
        lea  eax,[PA+eax*4]
        mov  edx,[eax]
        mov  [FX+ebp*4],edx
        mov  edx,[eax+4]
        mov  [FY+ebp*4],edx
        mov  edx,[eax+8]
        mov  [FD+ebp*4],edx
        mov  edx,[eax+12]
        mov  [FU+ebp*4],edx
        mov  edx,[eax+16]
        mov  [FV+ebp*4],edx
        ret

;  TPLANE: ESI = a corner (x y z u v), EBP = the plane -> EAX = how far
;  inside it: z - near; 2z - x; 2z + x; 2z - y; 2z + y.
TPLANE: mov  eax,[esi+8]
        cmp  ebp,0
        jne  .1
        sub  eax,TCLIPN
        ret
.1:     add  eax,eax
        cmp  ebp,1
        jne  .2
        sub  eax,[esi]
        ret
.2:     cmp  ebp,2
        jne  .3
        add  eax,[esi]
        ret
.3:     cmp  ebp,3
        jne  .4
        sub  eax,[esi+4]
        ret
.4:     add  eax,[esi+4]
        ret

;  TCLIP: PA (PN corners) cut by plane EBP into PB (QN corners).
;  In C:   for each edge s -> e:  if e in { if s out, cross; e }
;                                 else if s in, cross
TCLIP:  push esi
        mov  dword [QN],0
        mov  edi,PB
        mov  ecx,[PN]
        mov  ebx,ecx
        dec  ebx                ; EBX = s, the last corner first
        xor  edx,edx            ; EDX = e
.e:     push ecx
        push edx
        push ebx
        lea  esi,[edx+edx*4]
        lea  esi,[PA+esi*4]
        call TPLANE
        mov  [TCe],eax          ; e's distance
        pop  ebx
        push ebx
        lea  esi,[ebx+ebx*4]
        lea  esi,[PA+esi*4]
        call TPLANE
        mov  [TCs],eax          ; s's distance
        pop  ebx
        pop  edx
        cmp  dword [TCe],0
        jl   .eout
        cmp  dword [TCs],0
        jge  .ein
        call .cross
.ein:   lea  esi,[edx+edx*4]
        lea  esi,[PA+esi*4]
        call .copy
        jmp  .nx
.eout:  cmp  dword [TCs],0
        jl   .nx
        call .cross
.nx:    mov  ebx,edx
        inc  edx
        pop  ecx
        cmp  edx,ecx
        jb   .e
        pop  esi
        ret
;  .copy: ESI = a corner -> the next of PB
.copy:  cmp  dword [QN],9
        jae  .cx
        push ecx
        mov  ecx,5
.c5:    mov  eax,[esi]
        mov  [edi],eax
        add  esi,4
        add  edi,4
        dec  ecx
        jnz  .c5
        pop  ecx
        inc  dword [QN]
.cx:    ret
;  .cross: where the edge s -> e meets the plane: s + (e - s) * ds / (ds - de)
.cross: cmp  dword [QN],9
        jae  .cx
        push ecx
        push edx
        push ebx
        lea  esi,[ebx+ebx*4]
        lea  esi,[PA+esi*4]     ; ESI = s
        lea  ecx,[edx+edx*4]
        lea  ecx,[PA+ecx*4]     ; ECX = e
        mov  ebx,[TCs]
        sub  ebx,[TCe]          ; EBX = ds - de, never nought: they differ in sign
        mov  [TCd],ebx
        xor  ebx,ebx
.k:     mov  eax,[ecx+ebx*4]
        sub  eax,[esi+ebx*4]    ; e - s
        imul dword [TCs]        ; EDX:EAX = (e - s) * ds
        idiv dword [TCd]        ; EAX = (e - s) * ds / (ds - de)
        add  eax,[esi+ebx*4]
        mov  [edi],eax
        add  edi,4
        inc  ebx
        cmp  ebx,5
        jb   .k
        inc  dword [QN]
        pop  ebx
        pop  edx
        pop  ecx
        ret
TCs     dd 0
TCe     dd 0
TCd     dd 0

; ============================================================================
;  TFACE - one triangle, FX..FV[0..2], to the screen
; ============================================================================
TFACE:  mov  [savesp],sp        ; a divide that overflows comes back from here
        ; the area, in 256ths of a pixel: the turn of its corners
        mov  eax,[FX+4]
        sub  eax,[FX]
        mov  ebx,[FY+8]
        sub  ebx,[FY]
        imul eax,ebx
        mov  ecx,[FX+8]
        sub  ecx,[FX]
        mov  ebx,[FY+4]
        sub  ebx,[FY]
        imul ecx,ebx
        sub  eax,ecx            ; EAX = (x1-x0)(y2-y0) - (x2-x0)(y1-y0)
if TCULL = 1
        cmp  eax,64
        jl   .no                ; its back, or a sliver: not drawn
else
        neg  eax
        cmp  eax,64
        jl   .no
        push eax
        call .swap              ; turned: corners 1 and 2 change places
        pop  eax
end if
        mov  [TArea],eax
        inc  dword [TDrawn]
        ; the steps across and down of D, and of u and v
        mov  esi,FD
        call TGRAD
        mov  [TdD],eax
        mov  [TyD],edx
        test byte [TTex],1
        jz   .fill
        call TMIP               ; which size of the picture
        mov  esi,FU
        call TGRAD
        mov  [TdU],eax
        mov  [TyU],edx
        mov  esi,FV
        call TGRAD
        mov  [TdV],eax
        mov  [TyV],edx
.fill:  call TSCAN
.no:    ret
.swap:  mov  eax,[FX+4]
        xchg eax,[FX+8]
        mov  [FX+4],eax
        mov  eax,[FY+4]
        xchg eax,[FY+8]
        mov  [FY+4],eax
        mov  eax,[FD+4]
        xchg eax,[FD+8]
        mov  [FD+4],eax
        mov  eax,[FU+4]
        xchg eax,[FU+8]
        mov  [FU+4],eax
        mov  eax,[FV+4]
        xchg eax,[FV+8]
        mov  [FV+4],eax
        ret

;  TGRAD: ESI = an attribute's three values -> EAX = its step a pixel
;  across, EDX = a pixel down.
;      dA/dx = ((A1-A0)(y2-y0) - (A2-A0)(y1-y0)) * 16 / area
;      dA/dy = ((A2-A0)(x1-x0) - (A1-A0)(x2-x0)) * 16 / area
TGRAD:  mov  eax,[esi+4]
        sub  eax,[esi]
        mov  ebx,[FY+8]
        sub  ebx,[FY]
        imul ebx                ; EDX:EAX = (A1-A0)(y2-y0)
        mov  [TG0],eax
        mov  [TG0+4],edx
        mov  eax,[esi+8]
        sub  eax,[esi]
        mov  ebx,[FY+4]
        sub  ebx,[FY]
        imul ebx                ; EDX:EAX = (A2-A0)(y1-y0)
        sub  [TG0],eax
        sbb  [TG0+4],edx
        mov  eax,[TG0]
        mov  edx,[TG0+4]
        shld edx,eax,4
        shl  eax,4              ; * 16: the corners are in sixteenths
        idiv dword [TArea]
        push eax
        mov  eax,[esi+8]
        sub  eax,[esi]
        mov  ebx,[FX+4]
        sub  ebx,[FX]
        imul ebx                ; (A2-A0)(x1-x0)
        mov  [TG0],eax
        mov  [TG0+4],edx
        mov  eax,[esi+4]
        sub  eax,[esi]
        mov  ebx,[FX+8]
        sub  ebx,[FX]
        imul ebx                ; (A1-A0)(x2-x0)
        sub  [TG0],eax
        sbb  [TG0+4],edx
        mov  eax,[TG0]
        mov  edx,[TG0+4]
        shld edx,eax,4
        shl  eax,4
        idiv dword [TArea]
        mov  edx,eax
        pop  eax
        ret
TG0     dd 0,0

;  TMIP: the picture's size - texels against pixels. u and v are 16.16
;  texels of the 64 picture; area in 256ths of a pixel. Each halving makes
;  the texels a quarter as many; stop at about two to a pixel.
TMIP:   mov  eax,[FU+4]
        sub  eax,[FU]
        sar  eax,12             ; sixteenths of a texel
        mov  ebx,[FV+8]
        sub  ebx,[FV]
        sar  ebx,12
        imul eax,ebx
        mov  ecx,[FU+8]
        sub  ecx,[FU]
        sar  ecx,12
        mov  ebx,[FV+4]
        sub  ebx,[FV]
        sar  ebx,12
        imul ecx,ebx
        sub  eax,ecx            ; texels * 256, either sign
        cdq
        xor  eax,edx
        sub  eax,edx
        mov  ebx,[TArea]        ; pixels * 256
        add  ebx,ebx            ; two texels a pixel allowed
        xor  ecx,ecx            ; ECX = the level
.l:     cmp  eax,ebx
        jbe  .ok
        cmp  ecx,3
        jae  .ok
        shr  eax,2
        inc  ecx
        jmp  .l
.ok:    mov  eax,64
        shr  eax,cl
        dec  eax
        mov  [TMaskU],eax       ; size - 1
        shl  eax,6
        mov  [TMaskV],eax       ; (size - 1) * 64
        mov  eax,[TPic]
        add  eax,[TMipOff+ecx*4]
        mov  [TPicNow],eax
        ; u and v halved as many times
        xor  ebx,ebx
.h:     sar  dword [FU+ebx*4],cl
        sar  dword [FV+ebx*4],cl
        inc  ebx
        cmp  ebx,3
        jb   .h
        ret
TMipOff dd 0, 4096, 6144, 7168
TPicNow dd 0

; ============================================================================
;  TSCAN - the triangle's rows, top to bottom
;  The corners sorted by y; the long edge from top to bottom on one side,
;  the two short ones on the other. Each row's span from the edges, its
;  first pixel's D, u, v from the planes: A0 + dA/dx (x - x0) + dA/dy (y - y0).
; ============================================================================
TSCAN:  ; sort the corners by y: indices into TYTop, TYMid, TYBot
        xor  eax,eax
        mov  ebx,1
        mov  ecx,2
        mov  edx,[FY+eax*4]
        cmp  edx,[FY+ebx*4]
        jle  .s1
        xchg eax,ebx
.s1:    mov  edx,[FY+ebx*4]
        cmp  edx,[FY+ecx*4]
        jle  .s2
        xchg ebx,ecx
.s2:    mov  edx,[FY+eax*4]
        cmp  edx,[FY+ebx*4]
        jle  .s3
        xchg eax,ebx
.s3:    mov  [TYTop],eax
        mov  [TYMid],ebx
        mov  [TYBot],ecx
        ; the long edge is on the left if the middle corner is to the right
        ; of it: the turn top -> bottom -> middle
        mov  edx,[FX+ecx*4]
        sub  edx,[FX+eax*4]     ; bx - tx
        mov  esi,[FY+ebx*4]
        sub  esi,[FY+eax*4]     ; my - ty
        imul edx,esi
        mov  esi,[FX+ebx*4]
        sub  esi,[FX+eax*4]     ; mx - tx
        mov  edi,[FY+ecx*4]
        sub  edi,[FY+eax*4]     ; by - ty
        imul esi,edi
        sub  edx,esi            ; < 0: the middle is right of the long edge
        mov  byte [TLeftLong],0
        jge  .side
        mov  byte [TLeftLong],1
.side:  ; the long edge: top -> bottom
        mov  esi,[TYTop]
        mov  edi,[TYBot]
        call TWEDGE              ; EAX = x at the first row, EBX = its step
        cmp  byte [TLeftLong],1
        jne  .lr
        mov  [TXL],eax
        mov  [TSL],ebx
        jmp  .h1
.lr:    mov  [TXR],eax
        mov  [TSR],ebx
.h1:    ; the upper half: top -> middle
        mov  esi,[TYTop]
        mov  edi,[TYMid]
        call TWEDGE
        call .short
        mov  esi,[TYTop]
        mov  eax,[FY+esi*4]
        add  eax,15
        sar  eax,4
        mov  [TRow],eax         ; the first row: the top, rounded up
        mov  esi,[TYMid]
        mov  eax,[FY+esi*4]
        add  eax,15
        sar  eax,4
        mov  [TEnd],eax
        call TROWS
        ; the lower half: middle -> bottom
        mov  esi,[TYMid]
        mov  edi,[TYBot]
        call TWEDGE
        call .short
        mov  esi,[TYBot]
        mov  eax,[FY+esi*4]
        add  eax,15
        sar  eax,4
        mov  [TEnd],eax
        call TROWS
        ret
.short: cmp  byte [TLeftLong],1
        jne  .sl
        mov  [TXR],eax
        mov  [TSR],ebx
        ret
.sl:    mov  [TXL],eax
        mov  [TSL],ebx
        ret

;  TWEDGE: ESI, EDI = the edge's top and bottom corners -> EAX = its x at
;  the first whole row at or under the top, 16.16 pixels; EBX = the step a row.
TWEDGE:  mov  ecx,[FY+edi*4]
        sub  ecx,[FY+esi*4]     ; ECX = dy, sixteenths
        jle  .flat
        mov  eax,[FX+edi*4]
        sub  eax,[FX+esi*4]     ; dx, sixteenths
        cdq
        shld edx,eax,16
        shl  eax,16
        idiv ecx                ; EAX = dx/dy: pixels a row, 16.16
        mov  ebx,eax
        ; the first row's y, in sixteenths, less the top's
        mov  eax,[FY+esi*4]
        add  eax,15
        and  eax,not 15
        sub  eax,[FY+esi*4]     ; EAX = 0..15: the step down to the row
        imul ebx                ; EDX:EAX = step * that
        shrd eax,edx,4
        mov  ecx,[FX+esi*4]
        shl  ecx,12             ; x in 16.16
        add  eax,ecx
        ret
.flat:  mov  eax,[FX+esi*4]
        shl  eax,12
        xor  ebx,ebx
        ret

;  TROWS: rows TRow .. TEnd-1 between TXL and TXR, both stepped on.
TROWS:  mov  eax,[TRow]
        cmp  eax,[TEnd]
        jge  .out
        cmp  eax,[wymax]        ; under the screen, or under the cockpit's window
        jg   .out
        cmp  eax,0
        jl   .step
        call TSPAN
.step:  mov  eax,[TSL]
        add  [TXL],eax
        mov  eax,[TSR]
        add  [TXR],eax
        inc  dword [TRow]
        jmp  TROWS
.out:   ret

;  TSPAN: one row, TRow, from TXL to TXR.
TSPAN:  mov  ebx,[TXL]
        add  ebx,0FFFFh
        sar  ebx,16             ; EBX = the first pixel: the edge rounded up
        mov  ecx,[TXR]
        add  ecx,0FFFFh
        sar  ecx,16             ; ECX = one past the last
        cmp  ebx,0
        jge  .l
        xor  ebx,ebx
.l:     cmp  ecx,SCRW
        jle  .r
        mov  ecx,SCRW
.r:     sub  ecx,ebx
        jle  .out
        mov  [TCnt],ecx
        ; this pixel from corner 0: dx, dy in sixteenths
        mov  eax,ebx
        shl  eax,4
        sub  eax,[FX]
        mov  [TPx],eax
        mov  eax,[TRow]
        shl  eax,4
        sub  eax,[FY]
        mov  [TPy],eax
        mov  esi,FD
        mov  edi,TdD
        call TAT
        mov  ebp,eax            ; EBP = D, 22.8
        mov  eax,[TRow]
        imul eax,SCRW
        add  eax,ebx
        mov  edi,eax            ; EDI = the pixel
        test byte [TTex],1
        jnz  .tex
        ; ---- a plain colour
        mov  al,[TCol]
        mov  dl,al
.fp:    mov  eax,ebp
        shr  eax,8
        or   eax,[TTag]
        cmp  eax,[gs:edi*4]
        jbe  .fn
        mov  [gs:edi*4],eax
        mov  [es:edi],dl
.fn:    add  ebp,[TdD]
        inc  edi
        dec  dword [TCnt]
        jnz  .fp
.out:   ret
        ; ---- a picture
.tex:   push edi
        mov  esi,FU
        mov  edi,TdU
        call TAT
        mov  [TUu],eax
        mov  esi,FV
        mov  edi,TdV
        call TAT
        mov  edx,eax            ; EDX = v
        pop  edi
        mov  esi,[TUu]          ; ESI = u
.tp:    mov  eax,ebp
        shr  eax,8
        or   eax,[TTag]
        cmp  eax,[gs:edi*4]
        jbe  .tn
        mov  [gs:edi*4],eax
        mov  ecx,edx
        shr  ecx,10             ; the row: v * 64, fraction and all...
        and  ecx,[TMaskV]       ; ...the fraction and the wrap gone
        mov  eax,esi
        shr  eax,16
        and  eax,[TMaskU]
        add  eax,ecx
        add  eax,[TPicNow]
        movzx eax,byte [fs:eax] ; the texel's colour, 0..15
        mov  al,[TLutNow+eax]   ; its register at this light
        mov  [es:edi],al
.tn:    add  ebp,[TdD]
        add  esi,[TdU]
        add  edx,[TdV]
        inc  edi
        dec  dword [TCnt]
        jnz  .tp
        ret
TPx     dd 0
TPy     dd 0
TUu     dd 0

;  TAT: ESI = an attribute's three values, EDI = its step across (the step
;  down is 12 bytes on) -> EAX = its value at (TPx, TPy) from corner 0.
TAT:    mov  eax,[edi]
        imul dword [TPx]        ; dA/dx * dx (sixteenths)
        mov  [TG0],eax
        mov  [TG0+4],edx
        mov  eax,[edi+12]
        imul dword [TPy]
        add  [TG0],eax
        adc  [TG0+4],edx
        mov  eax,[TG0]
        mov  edx,[TG0+4]
        shrd eax,edx,4          ; the corners were in sixteenths
        add  eax,[esi]
        ret