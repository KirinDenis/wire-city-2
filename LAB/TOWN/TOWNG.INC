; ============================================================================
;  TOWNG.INC - THE TOWNS IN THE GAME: CITIES.BIN, every building drawn with
;  the square of ground it stands on, a depth for every pixel and a picture
;  on every wall.
;
;  CITIES.BIN came off the host's disk into HIMEM's, under SEL_TOWN (the
;  host's TOWN load, TOWNH.INC). Its layout is in TOOLS\TownGen\CityGen.cs:
;      "CITY", colours, pictures, kinds, buildings, corners, triangles
;      the colours, 3 bytes each           the DAC's 0..63
;      the kinds, 12 bytes each            corners, triangles, the first of
;                                          each in the pools, radius, how far
;                                          it is drawn
;      the corners, x y z words            from the building's foot, units
;      the triangles, 24 bytes each        a b c (the kind's own), what it is
;                                          made of, the colour or picture, the
;                                          light for each of four turns, u v x3
;      the squares, 4096 x (first, count)  which buildings stand in a square
;      the buildings, 8 bytes each         x z y, the kind, the turn and facade
;      the pictures, 7680 bytes each       64, 32, 16, 8 across, rows 64 apart
;  After them, at TWORK, one building's corners as the frame sees them.
;
;  HOW THE BUILDINGS JOIN THE PAINTER. GROUND draws its squares far to
;  near, and DRAWQUAD calls TOWNSQ straight after each square's two
;  triangles: the square's buildings go down on top of their own ground,
;  and every nearer square - a hill in front of them - is drawn after and
;  hides them. Nothing is sorted that was not sorted already. Between one
;  building and another the depth buffer decides.
;
;  A BUILDING, in TBUILD:
;    1. too far for its kind (a house 800 m, a tower 8 km) - gone;
;       behind the eye or well off to a side - gone
;    2. further than TEXFAR its walls take their picture's average colour:
;       a far wall is a few pixels, and the colour is all a picture would
;       have shown
;    3. its corners turned by its own quarter turn, then to the eye - the
;       heading, then the pitch - in sixteenths of a unit; if in front, its
;       depth D = 2^22 * NEARZ / z and its place on the screen, by the roll
;    4. every triangle: all corners past one side - gone; all inside - to
;       the filler; some out - cut by the near plane and a band round the
;       screen, and the pieces filled
;
;  THE DEPTH BUFFER IS NEVER CLEARED. It holds a double word a pixel:
;  the frame's number in the top byte, the depth under it. A pixel left
;  from an older frame has a smaller number on top, so it is always
;  "further" than anything this frame draws: one compare does both jobs.
;  Only when the byte wraps round, every 255 frames, is it cleared.
;
;  THE PICTURE A TRIANGLE TAKES: the one of its four sizes whose texel is
;  about one pixel - the triangle's area in texels against its area in
;  pixels, a quarter for each halving. That is what stops the shimmer.
; ============================================================================

TWORK    = 288*1024           ; one building's corners, in SEL_TOWN
TCLIPN   = 40*16              ; NEARZ in sixteenths of a unit
TCULL    = 0                  ; 0: a triangle drawn when its area is negative
TEXFAR   = 2000               ; past 800 m a wall is its picture's colour
CAVG     = 20                 ; the pictures' averages: colours 20 on

; ---- the corner table, 32 bytes a corner --------------------------------------
CW_X     = 0                  ; the eye's x, y, z, in sixteenths of a unit
CW_Y     = 4
CW_Z     = 8
CW_SX    = 12                 ; the screen, in sixteenths of a pixel
CW_SY    = 16
CW_D     = 20                 ; the depth: 2^22 * NEARZ / z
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

; ---- the towns' data --------------------------------------------------------------
TownOn   db 0                 ; 1: the host found CITIES.BIN
TInit    db 0                 ; 1: TINIT has run
TTYOFF   dd 0                 ; where the kinds start, in SEL_TOWN
TVPOFF   dd 0                 ; ...the corners
TTPOFF   dd 0                 ; ...the triangles
TSQOFF   dd 0                 ; ...the squares
TINOFF   dd 0                 ; ...the buildings
TPOFF    dd 0                 ; ...the pictures
TTag     dd 0                 ; the frame's number, in the top byte
TFrame   db 0
TSlot    db 20,24,28,32,36,40,44, 64,68,72,76,80,84,88
         db 96,100,104,108,112,116,120,124
         db 208,212,216,220,224,228,232,236,240,244,248,252
TLut     rb 64                ; [light*16 + texel colour] = its DAC register
TLutNow  rb 16                ; the triangle's own sixteen
TCol     db 0                 ; the triangle: its DAC register, flat...
TTex     db 0                 ;  ...1 if it has a picture
TPic     dd 0                 ;  ...which picture, its offset in SEL_TOWN
TMaskU   dd 0                 ; the size's mask across...
TMaskV   dd 0                 ;  ...and down, times 64
TCnt     dd 0                 ; pixels left in a span
TdD      dd 0                 ; the steps across: depth...
TdU      dd 0                 ;  ...u...
TdV      dd 0                 ;  ...v
TyD      dd 0                 ; ...and down
TyU      dd 0
TyV      dd 0
TArea    dd 0
TDrawn   dd 0                 ; triangles drawn, this frame
TBlds    dd 0                 ; buildings drawn, this frame
; the building being drawn
TBX      dd 0                 ; its foot from the eye: east...
TBY      dd 0                 ;  ...up...
TBZ      dd 0                 ;  ...north, units
TBKind   dd 0                 ; its kind's line
TBTurn   dd 0                 ; its quarter turns
TBFac    dd 0                 ; its facade's picture
TBNear   db 0                 ; 1: near enough for pictures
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
;  TOWNPAL - the towns' colours into the DAC, four lights each, at the
;  registers the game leaves free (TSlot). RAMPS jumps here at its end.
; ============================================================================
TOWNPAL:
        cmp  byte [TownOn],0
        je   .out
        pushad
        push fs
        mov  ax,SEL_TOWN
        mov  fs,ax
        movzx ecx,word [fs:4]   ; ECX = the colours
        cmp  ecx,34
        jbe  .n
        mov  ecx,34
.n:     xor  esi,esi            ; ESI = the colour
.c:     mov  dx,3C8h
        mov  al,[TSlot+esi]
        out  dx,al              ; from its first register...
        inc  dx
        xor  ebx,ebx            ; EBX = the light, 0..3
.l:     xor  edi,edi            ; EDI = red, green, blue
.p:     lea  eax,[esi+esi*2]
        movzx eax,byte [fs:16+eax+edi]  ; AL = the colour's part, 0..63
        lea  ebp,[ebx+ebx*4]    ; EBP = light * 5
        lea  ebp,[ebp*4+40]     ; EBP = 40 + light * 20: a hundredth
        imul eax,ebp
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
        pop  fs
        popad
.out:   ret

; ============================================================================
;  TINIT - once: where the tables are, the light table, the depths cleared
; ============================================================================
TINIT:  mov  byte [TInit],1
        cmp  dword [fs:0],'CITY'
        jne  .bad
        movzx eax,word [fs:4]   ; the colours
        lea  eax,[eax+eax*2+16]
        mov  [TTYOFF],eax       ; the kinds after the colours
        movzx ecx,word [fs:8]
        imul ecx,12
        add  eax,ecx
        mov  [TVPOFF],eax       ; the corners after the kinds
        movzx ecx,word [fs:12]
        imul ecx,6
        add  eax,ecx
        mov  [TTPOFF],eax       ; the triangles after the corners
        movzx ecx,word [fs:14]
        imul ecx,24
        add  eax,ecx
        mov  [TSQOFF],eax       ; the squares after the triangles
        add  eax,4096*4
        mov  [TINOFF],eax       ; the buildings after the squares
        movzx ecx,word [fs:10]
        shl  ecx,3
        add  eax,ecx
        mov  [TPOFF],eax        ; the pictures after the buildings
        movzx ecx,word [fs:6]
        imul ecx,7680
        add  eax,ecx
        cmp  eax,TWORK          ; all of it below the corner table?
        ja   .bad
        ; the light table: texel colour t at light l is TSlot[t] + l
        xor  ebx,ebx
.lt:    mov  eax,ebx
        and  eax,15
        mov  al,[TSlot+eax]
        mov  ecx,ebx
        shr  ecx,4
        add  al,cl
        mov  [TLut+ebx],al
        inc  ebx
        cmp  ebx,64
        jb   .lt
        call ZCLEAR
        call TOWNPAL
        ret
.bad:   mov  byte [TownOn],0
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
;  TOWNBEGIN - once a frame, before the ground: the frame's number for the
;  depths (and the depths cleared when it wraps round)
; ============================================================================
TOWNBEGIN:
        cmp  byte [TownOn],0
        je   .ret
        pushad
        push fs
        mov  ax,SEL_TOWN
        mov  fs,ax
        cmp  byte [TInit],0
        jne  .go
        call TINIT
        cmp  byte [TownOn],0
        je   .out
.go:    mov  dword [TDrawn],0
        mov  dword [TBlds],0
        inc  byte [TFrame]
        jnz  .tag
        call ZCLEAR             ; round again: the old numbers would win
        mov  byte [TFrame],1
.tag:   movzx eax,byte [TFrame]
        shl  eax,24
        mov  [TTag],eax
.out:   pop  fs
        popad
.ret:   ret

; ============================================================================
;  TOWNSQ - the buildings of one square of ground. SI = the square's slot
;  in the ground's cache, as DRAWQUAD has it: (east * TSIDE + north) * 2,
;  counted from the node NR back from the eye's.
; ============================================================================
TOWNSQ: cmp  byte [TownOn],0
        je   .ret
        cmp  byte [TInit],0
        je   .ret
        pushad
        push es
        push fs
        push gs
        push word [savesp]      ; the ground's: TFACE sets its own
        mov  ax,SEL_TOWN
        mov  fs,ax
        mov  ax,SEL_WB
        mov  es,ax
        mov  ax,SEL_ZB
        mov  gs,ax
        movzx eax,si
        shr  eax,1              ; EAX = east * TSIDE + north
        xor  edx,edx
        mov  ecx,TSIDE
        div  ecx                ; EAX = east, EDX = north, in the cache
        add  ax,[camgi]
        sub  ax,NR
        and  eax,63             ; EAX = the map's node, east
        add  dx,[camgj]
        sub  dx,NR
        and  edx,63             ; EDX = ...north
        shl  eax,6
        add  eax,edx            ; EAX = the square's number: east * 64 + north
        mov  ebx,[TSQOFF]
        movzx ecx,word [fs:ebx+eax*4+2] ; ECX = how many buildings
        jecxz .out
        movzx esi,word [fs:ebx+eax*4]   ; ESI = the first
        shl  esi,3
        add  esi,[TINOFF]
.b:     push ecx
        push esi
        call TBUILD
        pop  esi
        pop  ecx
        add  esi,8
        dec  ecx
        jnz  .b
.out:   pop  word [savesp]
        pop  gs
        pop  fs
        pop  es
        popad
.ret:   ret

; ============================================================================
;  TBUILD - one building. ESI = its 8 bytes in SEL_TOWN.
; ============================================================================
TBUILD: mov  ax,[fs:esi]
        sub  ax,[camx]
        movsx ebx,ax            ; EBX = its foot east of the eye: a word, and
        mov  [TBX],ebx          ;  it wraps right round the map
        mov  ax,[fs:esi+2]
        sub  ax,[camz]
        movsx ecx,ax
        mov  [TBZ],ecx          ; ECX = north of the eye
        mov  ax,[fs:esi+4]
        sub  ax,[camy]
        movsx eax,ax
        mov  [TBY],eax          ; up from the eye
        movzx eax,byte [fs:esi+6]
        imul eax,12
        add  eax,[TTYOFF]
        mov  [TBKind],eax       ; EAX = its kind's line
        movzx edx,byte [fs:esi+7]
        mov  edi,edx
        and  edx,3
        mov  [TBTurn],edx
        shr  edi,2
        mov  [TBFac],edi
        ; how far: the longer of the two, and half the shorter
        mov  edx,ebx
        sar  edx,31
        xor  ebx,edx
        sub  ebx,edx            ; EBX = |east|
        mov  edx,ecx
        sar  edx,31
        xor  ecx,edx
        sub  ecx,edx            ; ECX = |north|
        cmp  ebx,ecx
        jae  .m
        xchg ebx,ecx
.m:     shr  ecx,1
        add  ebx,ecx            ; EBX = about the distance
        movzx ecx,word [fs:eax+10]
        cmp  ebx,ecx            ; past its kind's reach?
        ja   .gone
        mov  byte [TBNear],0
        cmp  ebx,TEXFAR
        ja   .far
        mov  byte [TBNear],1
.far:   ; behind, or off to a side? Turned by the heading only, its middle
        ; against its radius: a cheap test, and it only has to be safe
        movzx edi,word [fs:eax+8]   ; EDI = its radius
        movsx eax,word [hsin]
        imul eax,[TBX]
        movsx edx,word [hcos]
        imul edx,[TBZ]
        add  eax,edx
        sar  eax,8              ; EAX = how far ahead
        lea  ecx,[eax+edi*2]
        cmp  ecx,0
        jl   .gone              ; all of it behind
        movsx ebx,word [hcos]
        imul ebx,[TBX]
        movsx edx,word [hsin]
        imul edx,[TBZ]
        sub  ebx,edx
        sar  ebx,8              ; EBX = how far across
        mov  edx,ebx
        sar  edx,31
        xor  ebx,edx
        sub  ebx,edx
        sub  ebx,edi
        sub  ebx,edi            ; |across| less two radii...
        cmp  ebx,ecx            ; ...past the ahead plus two: a right angle
        jg   .gone              ;  each side - wider than the lens, and safe
        inc  dword [TBlds]
        call TCORNERS
        call TTRIS
.gone:  ret

;  TCORNERS - the building's corners, turned by its quarter turns, then to
;  the eye, into the table at TWORK.
TCORNERS:
        mov  eax,[TBKind]
        movzx ecx,word [fs:eax]     ; ECX = its corners
        movzx esi,word [fs:eax+4]   ; the first, in the pool
        imul esi,6
        add  esi,[TVPOFF]
        mov  edi,TWORK
.v:     push ecx
        movsx ebx,word [fs:esi]     ; x
        movsx ecx,word [fs:esi+4]   ; z
        mov  eax,[TBTurn]           ; (x, z) -> (z, -x), so many times
        test eax,eax
        jz   .t
.tn:    xchg ebx,ecx
        neg  ecx
        dec  eax
        jnz  .tn
.t:     add  ebx,[TBX]          ; EBX = wx
        add  ecx,[TBZ]          ; ECX = wz
        movsx ebp,word [fs:esi+2]
        add  ebp,[TBY]          ; EBP = wy
        shl  ebp,4              ; in sixteenths
        ; the heading
        movsx eax,word [hcos]
        imul eax,ebx            ; wx * hcos
        movsx edx,word [hsin]
        imul edx,ecx            ; wz * hsin
        sub  eax,edx
        sar  eax,4              ; EAX = ex, sixteenths
        mov  [fs:edi+CW_X],eax
        movsx eax,word [hsin]
        imul eax,ebx            ; wx * hsin
        movsx edx,word [hcos]
        imul edx,ecx            ; wz * hcos
        add  eax,edx
        sar  eax,4              ; EAX = z1, sixteenths
        mov  ecx,eax
        ; the pitch
        movsx eax,word [pcos]
        imul eax,ebp            ; wy * pcos
        movsx edx,word [psin]
        imul edx,ecx            ; z1 * psin
        sub  eax,edx
        sar  eax,8              ; EAX = ey
        mov  [fs:edi+CW_Y],eax
        mov  ebx,eax
        movsx eax,word [psin]
        imul eax,ebp            ; wy * psin
        movsx edx,word [pcos]
        imul edx,ecx            ; z1 * pcos
        add  eax,edx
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
;  TTRIS - the building's triangles
; ============================================================================
TTRIS:  mov  eax,[TBKind]
        movzx ecx,word [fs:eax+2]   ; ECX = its triangles
        movzx esi,word [fs:eax+6]   ; the first, in the pool
        imul esi,24
        add  esi,[TTPOFF]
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
        push eax
        mov  edx,[TBTurn]
        movzx edx,byte [fs:esi+8+edx]   ; EDX = its light, for this turn
        movzx eax,byte [fs:esi+7]       ; EAX = its colour, or picture
        mov  byte [TTex],0
        cmp  byte [fs:esi+6],0
        je   .flat              ; a plain colour
        cmp  byte [fs:esi+6],2
        jne  .pic
        mov  eax,[TBFac]        ; the building's own facade
.pic:   cmp  byte [TBNear],0
        jne  .tex
        add  eax,CAVG           ; far: the picture's average colour
        jmp  .flat
.tex:   mov  byte [TTex],1
        imul eax,7680
        add  eax,[TPOFF]
        mov  [TPic],eax
        shl  edx,4
        mov  eax,dword [TLut+edx]
        mov  dword [TLutNow],eax
        mov  eax,dword [TLut+edx+4]
        mov  dword [TLutNow+4],eax
        mov  eax,dword [TLut+edx+8]
        mov  dword [TLutNow+8],eax
        mov  eax,dword [TLut+edx+12]
        mov  dword [TLutNow+12],eax
        jmp  .col
.flat:  cmp  eax,34
        jb   .fc
        mov  eax,33
.fc:    mov  al,[TSlot+eax]
        add  al,dl
        mov  [TCol],al
.col:   pop  eax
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
.z:     mov  eax,0A0000000h     ; 2^22 * 640: D = this / z
        xor  edx,edx
        div  ecx                ; EAX = D, 22 bits at most
        push eax
        imul eax,11
        shr  eax,6              ; EAX = r = D * 11/64 = FOCAL * 65536 / z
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
        cmp  eax,SCRH
        jge  .out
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