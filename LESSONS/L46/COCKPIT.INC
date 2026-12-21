; ============================================================================
;  COCKPIT.INC - OWL FLY III's cockpit round the world: a SKIN, PLACES for
;  the instruments, and a MASK the world is cut to.
;
;  THE SKIN is a picture, COCKPIT.BMP beside the game: 320 x 200, a byte a
;  pixel - the glass's own size, so COMPOSE doubles it with the HUD. Colour
;  nought is THE WINDOW: see-through, as nought has always been on the
;  glass. Its other colours are DAC registers 232..255, and the BMP's own
;  colour table says what they are; the hangar gave those six paints up.
;  TOOLS\SkinBmp made it from OWL FLY III's PANELIM.INC and PALPNL.INC -
;  repaint it in any editor that keeps 256 colours and it flies as painted.
;  The host carries it up with the aeroplanes' files, letters and all; the
;  game reads its header once (CKINIT) and then draws straight from it.
;
;  THE PLACES. The three dark screens, the strip under them, the plates
;  either side are where instruments go: OWL FLY III's PANELZO.INC has
;  them as numbers - the radar's square at 50..104 x 126..176, the middle
;  screen at 131..185 x 129..178, the right one at 213..267 x 126..176.
;  The skin is drawn first; what the instruments show is drawn over it.
;
;  THE MASK. OWL FLY III drew the whole world and painted the panel over
;  it - every row under the dash computed, then hidden. Here the skin is
;  read once for the last row that has any window in it - row 128 of the
;  skin, 297 of the screen; the world's fillers stop there (wymax), and the
;  lines too (clipy1). 182 of the 480 rows are never filled at all. And the
;  eye looks out of the window, not the screen's middle: straight ahead is
;  row 69 of the skin - OWL FLY III's own number, PZGLASSC - so 178 of the
;  screen (horiz), where the pilot's head would see it over the panel.
;
;  F2 takes it all down - the HUD alone, as in lesson 2D - and up again. The
;  eye outside (F3, F4, F5) has no cockpit round it.
;
;  FRAME's order, with the cockpit up:
;      ckview()      where the eye's middle is, where the world stops
;      the world     the ground, the traffic, the rounds - down to row 297
;      the glass     the HUD's gunsight and ladder, round row 69
;      ckdraw()      the skin over the glass
;      ckinst()      the instruments over the skin
;      compose()     the glass onto the world, doubled
;      ckbands()     the 40 rows above the glass, the 40 under it
; ============================================================================

CKFILE  = 10                    ; COCKPIT.BMP: the host's eleventh file
CKBASE  = 232                   ; its colours: DAC 232..255
CKNCOL  = 256-CKBASE            ; ...24 of them
CKMID   = 69                    ; straight ahead: row 69 of the skin
CKGY0   = 20                    ; the ladder's rows in the window: 20..118
CKGY1   = 118

ckok    db 0                    ; 1: COCKPIT.BMP was here and sane
ckon    db 1                    ; 1: the pilot wants it up (F2)
ckpix   dd 0                    ; where its pixels start in SEL_HANG: the
                                ;  picture's BOTTOM row - BMPs go upwards
ckbot   dd SCRH-1               ; the last screen row with window in it
CKCol   rb CKNCOL*3             ; its colours, 0..63, for the DAC
ckctop  db 0                    ; the band over the glass: the top row's colour
ckcbot  db 0                    ; ...and under it, the bottom row's
CKHist  rw 256                  ; CKMODE's tally

; ---- CKINIT: once, with FS = the hangar - is it a BMP we can read? ------------
;  A BMP: 'BM'; at 10 where the pixels start; at 14 the second header's
;  length (40); at 18 and 22 the width and height; at 28 the bits a pixel;
;  at 30 the packing, nought for none. Then the colour table, four bytes a
;  colour - blue, green, red, nought - and then the pixels, the bottom row
;  first. A picture we cannot read is no cockpit: the HUD alone, as before.
;  In C:
;
;      void ckinit(void)
;      {
;          unsigned char *f = hangar + dir[10].at;  long n = dir[10].len;
;          ckok = 0;
;          if (n < 1078 + 64000 || f[0] != 'B' || f[1] != 'M') return;
;          if (W(f+18) != 320 || W(f+22) != 200 || f[28] != 8 || W(f+30)) return;
;          if (W(f+10) + 64000 > n) return;
;          skin = f + W(f+10);                        /* the BOTTOM row */
;          for (i = 0; i < 24; i++) {                 /* 8 bits -> 6    */
;              unsigned char *c = f + 14 + W(f+14) + (232 + i)*4;
;              col[i] = (c[2] >> 2, c[1] >> 2, c[0] >> 2);
;          }
;          for (y = 199; y >= 0; y--)                 /* THE MASK       */
;              if (row y has a nought) break;
;          if (y < 0) return;                         /* no window      */
;          ckbot = 40 + 2*y + 1;
;          ckctop = mode(row 0);  ckcbot = mode(row 199);
;          ckok = 1;  ckpal();
;      }
CKINIT: pushad
        mov  byte [ckok],0          ; no cockpit until it is proved a BMP
        mov  esi,[fs:CKFILE*8]      ; ESI = where the file is
        mov  ecx,[fs:CKFILE*8+4]    ; ECX = how long
        cmp  ecx,1078+64000         ; long enough for the header and 64000?
        jb   .no
        cmp  word [fs:esi],'BM'     ; FASM puts 'B' in the low byte: as on disk
        jne  .no
        cmp  dword [fs:esi+18],320  ; 320 across...
        jne  .no
        cmp  dword [fs:esi+22],200  ; ...200 down, the bottom row first
        jne  .no
        cmp  word [fs:esi+28],8     ; a byte a pixel...
        jne  .no
        cmp  dword [fs:esi+30],0    ; ...not packed
        jne  .no
        mov  eax,[fs:esi+10]        ; EAX = where the pixels start, in the file
        lea  edx,[eax+64000]        ; EDX = where they end
        cmp  edx,ecx                ; all of them in the file?
        ja   .no
        add  eax,esi                ; EAX = where they start in the hangar
        mov  [ckpix],eax            ; ckpix = the bottom row's first pixel
        ; ---- the colours 232..255, eight bits to the DAC's six ----
        mov  ebx,[fs:esi+14]        ; EBX = the second header's length
        lea  ebx,[esi+ebx+14+CKBASE*4]  ; EBX = colour 232 in the table: the
                                    ;  file, the first header's 14, the second
                                    ;  header, and four bytes a colour
        xor  edi,edi                ; EDI = the colour, 0..23
.pal:   mov  al,[fs:ebx+2]          ; AL = its red, 0..255...
        shr  al,2                   ; ...over 4: the DAC's 0..63
        mov  [CKCol+edi+edi*2],al   ; CKCol[i*3] - EDI + EDI*2 is i*3, one LEA's
                                    ;  worth of address, no multiply
        mov  al,[fs:ebx+1]          ; green, the same
        shr  al,2
        mov  [CKCol+edi+edi*2+1],al
        mov  al,[fs:ebx]            ; blue: the BMP keeps them blue first
        shr  al,2
        mov  [CKCol+edi+edi*2+2],al
        add  ebx,4                  ; the next colour: four bytes on
        inc  edi                    ; i++
        cmp  edi,CKNCOL             ; all 24?
        jb   .pal
        ; ---- THE MASK: the last skin row with any window in it ----
        mov  edx,199                ; EDX = the row, from the bottom up
.fr:    mov  eax,199
        sub  eax,edx                ; EAX = 199 - y: the BMP's rows go upwards
        imul eax,eax,320            ; EAX = that row's start: 320 bytes a row
        add  eax,[ckpix]            ; EAX = its first pixel in the hangar
        mov  ecx,320                ; ECX = the pixels to look at
.fp:    cmp  byte [fs:eax],0        ; window here?
        je   .found                 ;   yes: this is the last window row
        inc  eax                    ; the next pixel
        loop .fp                    ; ECX-- and on, while there are any
        dec  edx                    ; none in this row: the row above
        jns  .fr                    ; ...until y goes below nought
        jmp  .no                    ; no window at all: nothing to look out of
.found: lea  eax,[edx*2+HUDTOP+1]   ; EAX = 40 + 2y + 1: skin row y is screen
        mov  [ckbot],eax            ;  rows 40+2y and 40+2y+1 - the second
        ; ---- THE BANDS' COLOURS: the commonest on the top row, and the bottom
        mov  ebx,[ckpix]
        add  ebx,199*320            ; EBX = the top row: last in the file
        call CKMODE                 ; AL = its commonest colour
        mov  [ckctop],al
        mov  ebx,[ckpix]            ; EBX = the bottom row: first in the file
        call CKMODE
        mov  [ckcbot],al
        mov  byte [ckok],1          ; a cockpit
        call CKPAL                  ; its colours into the DAC
.no:    popad
        ret

; ---- CKMODE: AL = the commonest colour, not the window, of the skin row at
;  FS:EBX. A tally of 256 words, and the biggest wins.
;  In C:
;
;      int mode(unsigned char *row)
;      {
;          unsigned short n[256] = {0};
;          for (x = 0; x < 320; x++) n[row[x]]++;
;          n[0] = 0;                                  /* never the window */
;          for (best = 0, c = 1; c < 256; c++) if (n[c] > n[best]) best = c;
;          return best;
;      }
CKMODE: push ebx
        push ecx
        push edi
        push es
        push ds
        pop  es                 ; ES = DS: STOSD writes ES:EDI
        mov  edi,CKHist         ; EDI = the tally
        xor  eax,eax            ; EAX = nought
        mov  ecx,128            ; 256 words = 128 double words
        cld
        rep  stosd              ; the tally to nought
        mov  ecx,320            ; ECX = the row's pixels
.t:     movzx eax,byte [fs:ebx] ; EAX = this pixel's colour, 0..255
        inc  word [CKHist+eax*2] ; n[c]++: a word each, so *2
        inc  ebx                ; the next pixel
        loop .t
        mov  word [CKHist],0    ; the window never wins
        xor  eax,eax            ; EAX = best = 0
        mov  ecx,1              ; ECX = c = 1
.b:     mov  di,[CKHist+ecx*2]  ; DI = n[c]
        cmp  di,[CKHist+eax*2]  ; more than n[best]?
        jbe  .bn
        mov  eax,ecx            ;   best = c
.bn:    inc  ecx                ; c++
        cmp  ecx,256
        jb   .b
        pop  es
        pop  edi
        pop  ecx
        pop  ebx
        ret                     ; AL = best

; ---- CKPAL: 232..255 into the DAC - HANGPAL ends here, after every RAMPS ---
;  And the panel's own few colours after them (CKPAL2). Port 3C8h takes the
;  first register, then 3C9h takes red, green, blue, and steps on by itself.
;  In C:
;
;      void ckpal(void)
;      {
;          if (!ckok) return;
;          outp(0x3C8, 232);  for (i = 0; i < 72; i++) outp(0x3C9, col[i]);
;          for (p = CKPAL2; p[0]; p += 4) {
;              outp(0x3C8, p[0]);  outp(0x3C9, p[1]);  outp(0x3C9, p[2]);  outp(0x3C9, p[3]);
;          }
;      }
CKPAL:  cmp  byte [ckok],0
        je   .x
        pushad
        mov  dx,3C8h
        mov  al,CKBASE
        out  dx,al              ; from register 232...
        inc  dx                 ; DX = 3C9h, the colour's port
        xor  esi,esi            ; ESI = the byte, 0..71
.c:     mov  al,[CKCol+esi]
        out  dx,al              ; ...red, green, blue, and on
        inc  esi
        cmp  esi,CKNCOL*3       ; all 72?
        jb   .c
        mov  esi,CKPAL2         ; and the panel's own: register, red, green, blue
.p:     mov  al,[esi]           ; AL = the register
        or   al,al              ; nought ends the list
        jz   .pd
        mov  dx,3C8h
        out  dx,al              ; this register...
        inc  dx
        mov  al,[esi+1]
        out  dx,al              ; ...its red...
        mov  al,[esi+2]
        out  dx,al              ; ...green...
        mov  al,[esi+3]
        out  dx,al              ; ...and blue
        add  esi,4              ; the next four
        jmp  .p
.pd:    popad
.x:     ret

; ---- CKKEY: F2 - the cockpit up or down ---------------------------------------
;  In C:   if (khit[F2]) { khit[F2] = 0;  ckon ^= 1; }
CKKEY:  cmp  byte [KHIT+SC_F2],0
        je   .x
        mov  byte [KHIT+SC_F2],0    ; seen: the press is used up
        xor  byte [ckon],1          ; ckon ^= 1: 1 -> 0 -> 1
.x:     ret

; ---- CKVIEW: before the world - where its middle is and where it stops -------
;  In C:
;
;      void ckview(void)
;      {
;          ckshow = ckok && ckon && cammode == 0;
;          horiz  = ckshow ? 40 + 2*69 : 240;
;          wymax  = clipy1 = ckshow ? ckbot : 479;
;          gcy    = ckshow ? 69 : 100;
;          gly0, gly1 = ckshow ? 20, 118 : 40, 172;
;      }
CKVIEW: mov  byte [ckshow],0
        mov  word [horiz],SCRH/2    ; the HUD alone: the screen's middle...
        mov  word [clipy1],SCRH-1   ;  ...and every row
        mov  dword [wymax],SCRH-1
        mov  word [gcy],100         ; the glass's middle
        mov  word [gly0],GLY0
        mov  word [gly1],GLY1
        cmp  byte [ckok],0          ; no skin?
        je   .x
        cmp  byte [ckon],0          ; taken down with F2?
        je   .x
        cmp  byte [cammode],0       ; the eye outside?
        jne  .x
        mov  byte [ckshow],1
        mov  word [horiz],HUDTOP+2*CKMID    ; 40 + 2*69 = 178: the window's
                                    ;  straight ahead, where the eye's axis
                                    ;  meets the screen - every projection
                                    ;  adds horiz, so the world moves up 62
        mov  eax,[ckbot]
        mov  [clipy1],ax            ; the lines stop under the window...
        mov  [wymax],eax            ; ...and the fillers: THE MASK
        mov  word [gcy],CKMID       ; the gunsight and the ladder round row 69
        mov  word [gly0],CKGY0
        mov  word [gly1],CKGY1
.x:     ret

; ---- HTAPES: the HUD's tapes - not with the cockpit up: it has its own -------
;  In C:   if (!ckshow) tapes();
HTAPES: cmp  byte [ckshow],0
        jne  .x
        jmp  TAPES                  ; its RET is ours
.x:     ret

; ---- CKDRAW: the skin onto the glass, over the HUD -----------------------------
;  In C:
;
;      void ckdraw(void)
;      {
;          if (!ckshow) return;
;          for (y = 0; y < 200; y++)  for (x = 0; x < 320; x++)
;              if ((c = skin[(199 - y)*320 + x]) != 0)  glass[y*320 + x] = c;
;      }
CKDRAW: cmp  byte [ckshow],0
        je   .ret
        pushad
        push es
        push fs
        mov  ax,SEL_BUF
        mov  es,ax              ; ES = the glass
        mov  ax,SEL_HANG
        mov  fs,ax              ; FS = the hangar: the skin
        mov  esi,[ckpix]
        add  esi,199*320        ; ESI = the file's last row: the picture's first
        xor  edi,edi            ; EDI = the glass, from its top row
        mov  edx,200            ; EDX = the rows
.row:   mov  ecx,320            ; ECX = the pixels in a row
.px:    mov  al,[fs:esi]        ; AL = the skin here
        inc  esi
        test al,al              ; the window?
        jz   .nx                ;   leave what is there: the HUD, or nought
        mov  [es:edi],al        ; the skin over it
.nx:    inc  edi
        loop .px
        sub  esi,640            ; ESI ran 320 on: back 320, and up the file 320
        dec  edx
        jnz  .row
        pop  fs
        pop  es
        popad
.ret:   ret

; ---- CKBANDS: the 40 rows over the glass and the 40 under it ------------------
;  The glass is 400 rows of the screen's 480. Above it the canopy goes on
;  upwards, under it the panel goes on down: each in its edge row's
;  commonest colour - the edge row itself, repeated, made stripes - and
;  only where that row is not window, so the sky beside a bar stays sky.
;  In C:
;
;      void ckbands(void)
;      {
;          if (!ckshow) return;
;          band(0,   skin row 0,   ckctop);
;          band(440, skin row 199, ckcbot);
;      }
;      void band(int y0, unsigned char *row, int c)
;      {
;          for (y = y0; y < y0 + 40; y++)  for (x = 0; x < 320; x++)
;              if (row[x]) world[y*640 + 2*x] = world[y*640 + 2*x + 1] = c;
;      }
CKBANDS:
        cmp  byte [ckshow],0
        je   .ret
        pushad
        push es
        push fs
        mov  ax,SEL_WB
        mov  es,ax              ; ES = the world
        mov  ax,SEL_HANG
        mov  fs,ax              ; FS = the skin
        mov  ebx,[ckpix]
        add  ebx,199*320        ; EBX = the skin's top row
        xor  edi,edi            ; EDI = screen row 0
        mov  ah,[ckctop]        ; AH = the canopy's colour
        call .band
        mov  ebx,[ckpix]        ; EBX = its bottom row
        mov  edi,(HUDTOP+400)*SCRW  ; EDI = screen row 440
        mov  ah,[ckcbot]        ; AH = the panel's colour
        call .band
        pop  fs
        pop  es
        popad
.ret:   ret
;  .band: forty screen rows from EDI in colour AH, where skin row EBX is not
;  the window
.band:  mov  edx,HUDTOP         ; EDX = 40 rows
.br:    mov  esi,ebx            ; ESI = the skin row, from its start
        mov  ecx,320
.bp:    mov  al,[fs:esi]        ; AL = the skin here
        inc  esi
        test al,al              ; window?
        jz   .bn                ;   leave the sky
        mov  al,ah              ; AX = the colour, twice
        mov  [es:edi],ax        ; two of the world's pixels: the glass is doubled
.bn:    add  edi,2              ; two screen pixels a skin pixel
        loop .bp
        dec  edx                ; a screen row done: 640 bytes, EDI is there
        jnz  .br
        ret

; ============================================================================
;  CKINST - THE INSTRUMENTS, on the skin's places. OWL FLY III's, drawn by
;  this lesson's own pens (TXT46, one pixel at a time) and in ten spare DAC
;  registers, so the hangar's paints are not touched:
;
;      the strip    under SPD ALT NAV HDG: the speed, the height, how far to
;                   the airfield in km, the heading in degrees
;      the lever    the throttle, a ladder of twelve rungs left of the radar:
;                   red at idle and at full, amber between
;      the radar    the left screen, heading-up: you at the middle pointing
;                   up, each aeroplane a cross - amber the one locked - and
;                   the airfield a cyan one. A pixel is 512 units
;      the map      the middle screen, north-up: the whole island out of
;                   HMAP, the sea, the low land and the hills; you white,
;                   the airfield cyan, the traffic red
;      the status   the right screen: the belt, the hull, the rails, the lever
;      the lamps    the plates either side: words dark until they light. The
;                   right-hand five - GEAR BRK FLAP WOW RWY - wait for the
;                   wheels
;  In C:
;
;      void ckinst(void)
;      {
;          if (!ckshow) return;
;          ckread();  ckthr();  ckradar();  ckmap();  ckstats();  cklamp();
;      }
; ============================================================================
PGRN    = 17                    ; THE PANEL'S COLOURS, at registers the game
PAMB    = 18                    ;  leaves free: green, amber, red...
PRED    = 19
PDIM    = 51                    ; ...the radar's dim green...
PWHT    = 52                    ; ...you...
PSEA    = 53                    ; ...the map's sea, low land, hills...
PLOW    = 54
PHIL    = 55
PRWY    = 63                    ; ...the airfield...
POFF    = 92                    ; ...and a lamp that is not lit
PZDIGY  = 193                   ; OWL FLY III's places (its DATA.INC and
PZTHRX  = 35                    ;  PANELZO.INC, measured on this same skin)
PZTHRY  = 176
RDCX    = 77                    ; the radar's middle, and its reach
RDCY    = 151
RDR     = 22
RZSH    = 9                     ; a radar pixel: 512 units, 2^9
MPX0    = 131                   ; the map's screen
MPY0    = 129
MPW     = 55
MPH     = 50
STX     = 217                   ; the status screen's first line
STY     = 131
LMPLX   = 14                    ; the lamps: the left column, the right,
LMPRX   = 289                   ;  the first row, ten rows apart
LMPY    = 130
RWYX    = 32*1024 - BIAS        ; DA NANG'S AIRFIELD: node (32, 22) of the
RWYZ    = 22*1024 - BIAS        ;  map - LAB\TOWN's DNGX, two nodes north

CKLIT   db 10 dup(0)            ; the lamps' colours this frame, nought = dark

; ---- CKPAL's other half: the panel's colours ----------------------------------
CKPAL2  db PGRN, 14,58,22,  PAMB, 63,44,10,  PRED, 63,16,12
        db PDIM,  6,22,10,  PWHT, 58,60,60,  PSEA,  4,10,24
        db PLOW, 10,26,10,  PHIL, 26,30,18,  PRWY, 20,56,62
        db POFF, 13,13,15,  0

CKINST: cmp  byte [ckshow],0
        je   .ret
        pushad
        push es
        mov  ax,SEL_BUF
        mov  es,ax              ; ES = the glass
        cld
        call CKREAD
        call CKTHR
        call CKRADAR
        call CKMAP
        call CKSTATS
        call CKLAMP
        mov  byte [tcol],HINK   ; the HUD's ink back
        mov  byte [nfill],' '
        xor  esi,esi            ; the top halves nought, as everyone expects
        xor  edi,edi
        pop  es
        popad
.ret:   ret

; ---- CKPX: one pixel, AL at (EBX, EDX). Keeps every register ------------------
;  In C:   glass[y*320 + x] = c;
CKPX:   push edi
        imul edi,edx,320        ; EDI = y * 320: the row's start
        add  edi,ebx            ; + x
        mov  [es:edi],al
        pop  edi
        ret

; ---- CKTX: the string at ESI, colour CL, at row EAX, column EBX ---------------
;  In C:   tcol = c;  txt46(y, x, s);
CKTX:   mov  [tcol],cl
        jmp  TXT46              ; its RET is ours

; ---- CKREAD: the strip - SPD ALT NAV HDG --------------------------------------
;  In C:
;
;      void ckread(void)
;      {
;          txt46(193, 124, "%03d", vel);
;          txt46(193, 141, "%05d", camy);
;          d = hsqrt(dx*dx + dz*dz) / 250;         /* to the airfield: 0.1 km */
;          txt46(193, 164, "%2d.%d", d / 10, d % 10);
;          txt46(193, 182, "%03d", heading * 45 / 32);
;      }
CKREAD: mov  byte [nfill],'0'   ; seven segments show every nought
        mov  ax,[vel]           ; SPD: the HUD's speed
        mov  di,CKNUM+2         ; DI = the third place: three digits
        mov  ecx,3              ; ECX whole: NUMOUT's LOOP counts with all 32
        call NUMOUT
        mov  byte [CKNUM+3],0   ; the string ends after three
        mov  eax,PZDIGY         ; under SPD
        mov  ebx,124
        mov  esi,CKNUM
        mov  cl,PGRN
        call CKTX
        mov  ax,[camy]          ; ALT: the height
        mov  di,CKNUM+4         ; five digits
        mov  ecx,5
        call NUMOUT
        mov  byte [CKNUM+5],0
        mov  eax,PZDIGY         ; under ALT
        mov  ebx,141
        mov  esi,CKNUM
        mov  cl,PGRN
        call CKTX
        ; NAV: how far to the airfield. Units are 0.4 m: 250 a tenth of a km
        mov  ax,RWYX
        sub  ax,[camx]          ; AX = dx, a signed word
        movsx eax,ax            ; EAX = dx, its sign carried into 32 bits
        imul eax,eax            ; EAX = dx^2
        mov  ecx,eax            ; ECX = it
        mov  ax,RWYZ
        sub  ax,[camz]          ; AX = dz
        movsx eax,ax
        imul eax,eax            ; EAX = dz^2
        add  eax,ecx            ; EAX = dx^2 + dz^2: under 2^31, each at most
                                ;  32768^2 = 2^30
        call HSQRT              ; EAX = the distance, in units: lesson 2D's root
        xor  edx,edx            ; EDX:EAX = it
        mov  ecx,250
        div  ecx                ; EAX = tenths of a km
        cmp  eax,999            ; more than 99.9 km?
        jbe  .nv
        mov  eax,999            ;   99.9: the strip has four places
.nv:    xor  edx,edx
        mov  ecx,10
        div  ecx                ; EAX = km, EDX = the tenth
        add  dl,'0'             ; DL = the tenth's digit
        mov  [CKNAV+3],dl       ; "dd.t"
        mov  byte [nfill],' '   ; the km without a nought in front
        mov  di,CKNAV+1         ; DI = the km's last place
        mov  ecx,2              ; two places
        call NUMOUT
        mov  eax,PZDIGY         ; under NAV
        mov  ebx,164
        mov  esi,CKNAV
        mov  cl,PGRN
        call CKTX
        mov  byte [nfill],'0'
        movzx eax,word [heading]    ; HDG: 256 a circle...
        and  eax,255                ; (the low byte: the circle once round)
        imul eax,eax,45             ; ...so * 360/256 = * 45/32: * 45...
        shr  eax,5                  ; ...and / 32
        mov  di,CKNUM+2
        mov  ecx,3              ; ECX whole: NUMOUT's LOOP counts with all 32
        call NUMOUT
        mov  byte [CKNUM+3],0
        mov  eax,PZDIGY         ; under HDG
        mov  ebx,182
        mov  esi,CKNUM
        mov  cl,PGRN
        call CKTX
        mov  byte [CKNUM+3],'0'     ; CKNUM whole again for the next frame
        ret

; ---- CKTHR: the lever's ladder - throt * 3 / 16 rungs lit, of twelve ---------
;  In C:
;
;      void ckthr(void)
;      {
;          for (i = 0; i < throt * 3 / 16; i++)             /* 0..12 lit */
;              for (x = 35; x < 40; x++)
;                  glass[(176 - 2*i)*320 + x] = (i < 2 || i >= 10) ? RED : AMBER;
;      }
CKTHR:  movzx ecx,word [throt]  ; ECX = the lever, 0..64
        imul ecx,ecx,3          ; * 3...
        shr  ecx,4              ; ...  / 16: ECX = the rungs lit, 0..12
        xor  esi,esi            ; ESI = the rung
        mov  edx,PZTHRY         ; EDX = its row, climbing two at a time
.r:     cmp  esi,ecx
        jae  .x                 ; above the lever: the picture shows through
        mov  al,PAMB
        cmp  esi,2
        jb   .red
        cmp  esi,10
        jb   .c
.red:   mov  al,PRED            ; idle and full: the two ends you must KNOW
.c:     mov  ebx,PZTHRX         ; EBX = the rung's left end
.w:     call CKPX
        inc  ebx
        cmp  ebx,PZTHRX+5       ; five pixels wide
        jb   .w
        sub  edx,2              ; the next rung two rows up
        inc  esi
        cmp  esi,12
        jb   .r
.x:     ret

; ---- CKRADAR: the left screen, heading-up -------------------------------------
;  Everything is turned into YOUR frame, so the nose is always up: the
;  engine's ROTXZ (E_M3D.INC), the turn the ground takes before it is drawn.
;      x' = x cos(h) - z sin(h)       right of the nose
;      z' = x sin(h) + z cos(h)       ahead of it
;  then 512 units a pixel, and anything past 22 pixels is off the scope.
;  In C:
;
;      void ckradar(void)
;      {
;          for (k = -21; k < 22; k += 3) { px(77 + k, 151, DIM);  px(77, 151 + k, DIM); }
;          blip(RWYX - camx, RWYZ - camz, CYAN);
;          for (i = 0; i < 5; i++) if (!pst[i])
;              blip(pax[i] - camx, paz[i] - camz, i == lockt ? AMBER : RED);
;          px(77, 150, WHITE);  px(76, 151, WHITE);  px(78, 151, WHITE);
;      }
;      void blip(int dx, int dz, int c)
;      {
;          rotxz(dx, dz);  x = rc_x >> 9;  z = rc_z >> 9;
;          if (abs(x) > 21 || abs(z) > 21) return;
;          plus(77 + x, 151 - z, c);                  /* ahead is up */
;      }
CKRADAR:
        mov  al,PDIM            ; the cross: a dot every third pixel
        mov  ecx,-RDR+1         ; ECX = k, from -21
.cr:    lea  ebx,[ecx+RDCX]     ; (77 + k, 151): across
        mov  edx,RDCY
        call CKPX
        mov  ebx,RDCX           ; (77, 151 + k): down
        lea  edx,[ecx+RDCY]
        call CKPX
        add  ecx,3              ; k += 3
        cmp  ecx,RDR
        jl   .cr
        mov  ax,RWYX            ; the airfield, from you
        sub  ax,[camx]
        mov  [wdx],ax           ; ROTXZ takes wdx, wdz
        mov  ax,RWYZ
        sub  ax,[camz]
        mov  [wdz],ax
        mov  cl,PRWY
        call .blip
        xor  esi,esi            ; the traffic: ESI = the slot
.p:     cmp  byte [pst+esi],0   ; a wreck is not on the scope
        jne  .n
        mov  ax,[pax+esi*2]     ; a word each: *2
        sub  ax,[camx]
        mov  [wdx],ax
        mov  ax,[paz+esi*2]
        sub  ax,[camz]
        mov  [wdz],ax
        mov  cl,PRED
        mov  eax,esi
        cmp  al,[lockt]         ; the locked one?
        jne  .c
        mov  cl,PAMB
.c:     call .blip
.n:     inc  esi
        cmp  esi,NPLANE
        jb   .p
        mov  al,PWHT            ; you: a caret at the middle, nose up
        mov  ebx,RDCX
        mov  edx,RDCY-1
        call CKPX
        inc  edx
        dec  ebx
        call CKPX
        add  ebx,2
        call CKPX
        ret
;  .blip: wdx, wdz from you -> a cross of colour CL, if it is on the scope
.blip:  push esi
        push ecx
        call ROTXZ              ; rc_x = right of the nose, rc_z = ahead
        pop  ecx
        pop  esi
        movsx ebx,word [rc_x]   ; EBX = x', signed
        sar  ebx,RZSH           ; / 512, the sign kept: SAR, not SHR
        movsx edx,word [rc_z]   ; EDX = z'
        sar  edx,RZSH
        cmp  ebx,RDR-1          ; off the scope, either side?
        jg   .bx
        cmp  ebx,-RDR+1
        jl   .bx
        cmp  edx,RDR-1          ; ...ahead or behind?
        jg   .bx
        cmp  edx,-RDR+1
        jl   .bx
        add  ebx,RDCX           ; EBX = 77 + x
        neg  edx                ; ahead is up the screen
        add  edx,RDCY           ; EDX = 151 - z
        mov  al,cl
        call CKPX               ; the middle...
        dec  ebx
        call CKPX               ; ...left...
        add  ebx,2
        call CKPX               ; ...right...
        dec  ebx
        dec  edx
        call CKPX               ; ...above...
        add  edx,2
        call CKPX               ; ...below: a plus
.bx:    ret

; ---- CKMAP: the middle screen - the island, north up ---------------------------
;  A screen pixel (x, y) is the map's node (x * 64/55, (49 - y) * 64/50):
;  1192/1024 and 1311/1024, two multiplies and two shifts, no divide.
;  In C:
;
;      void ckmap(void)
;      {
;          for (y = 0; y < 50; y++)  for (x = 0; x < 55; x++) {
;              h = hmap[(x * 1192 >> 10) * 64 + ((49 - y) * 1311 >> 10)];
;              px(131 + x, 129 + y, h == 0 ? SEA : h < 16 ? LOW : HILL);
;          }
;          dot(RWYX, RWYZ, CYAN);
;          for (i = 0; i < 5; i++) if (!pst[i]) dot(pax[i], paz[i], RED);
;          dot(camx, camz, WHITE);
;      }
;      void dot(int x, int z, int c)               /* the world, 65536 wide */
;      {
;          sx = 131 + (x + 8192) * 55 / 65536;
;          sy = 178 - (z + 8192) * 50 / 65536;
;          px(sx, sy, c);  px(sx + 1, sy, c);
;      }
CKMAP:  xor  edx,edx            ; EDX = the row on the screen, 0..49
.y:     mov  edi,MPH-1
        sub  edi,edx            ; EDI = 49 - y: north is up
        imul edi,edi,1311       ; * 64/50, as 1311/1024...
        shr  edi,10             ; ...: EDI = j, the node north
        xor  ebx,ebx            ; EBX = the column, 0..54
.x:     mov  eax,ebx
        imul eax,eax,1192       ; x * 64/55, as 1192/1024...
        shr  eax,10             ; ...: EAX = i, the node east
        shl  eax,6              ; i * 64: HMAP is a row of 64 a node east
        add  eax,edi            ; + j
        mov  cl,[HMAP+eax]      ; CL = its height
        mov  al,PSEA
        or   cl,cl              ; nought: the sea
        jz   .c
        mov  al,PLOW
        cmp  cl,16              ; a hundred metres: the hills start
        jb   .c
        mov  al,PHIL
.c:     push ebx
        push edx
        add  ebx,MPX0           ; onto the middle screen
        add  edx,MPY0
        call CKPX
        pop  edx
        pop  ebx
        inc  ebx
        cmp  ebx,MPW
        jb   .x
        inc  edx
        cmp  edx,MPH
        jb   .y
        ; the airfield, the traffic, and you last, on top
        mov  ax,RWYX
        mov  dx,RWYZ
        mov  cl,PRWY
        call .dot
        xor  esi,esi
.p:     cmp  byte [pst+esi],0
        jne  .n
        mov  ax,[pax+esi*2]
        mov  dx,[paz+esi*2]
        mov  cl,PRED
        call .dot
.n:     inc  esi
        cmp  esi,NPLANE
        jb   .p
        mov  ax,[camx]
        mov  dx,[camz]
        mov  cl,PWHT
        call .dot
        ret
;  .dot: world AX east, DX north -> two pixels of CL on the map
.dot:   add  ax,BIAS            ; unsigned now: 0..65535 across the island
        add  dx,BIAS
        movzx ebx,ax
        imul ebx,ebx,MPW        ; * 55...
        shr  ebx,16             ; ... / 65536: EBX = 0..54
        movzx edx,dx
        imul edx,edx,MPH        ; * 50 / 65536: EDX = 0..49
        shr  edx,16
        neg  edx                ; north up: 178 - it
        add  edx,MPY0+MPH-1
        add  ebx,MPX0
        cmp  ebx,MPX0+MPW-1     ; the right edge: keep the second pixel in
        jb   .d2
        dec  ebx
.d2:    mov  al,cl
        call CKPX
        inc  ebx
        call CKPX
        ret

; ---- CKSTATS: the right screen --------------------------------------------------
;  In C:
;
;      void ckstats(void)
;      {
;          txt46(131, 217, "GUN %3d", ammo);
;          txt46(139, 217, "HULL %d", hull);              /* red at one */
;          txt46(147, 217, "MSL %d", msls);
;          txt46(155, 217, "THR %3d", throt * 25 / 16);   /* per cent */
;      }
CKSTATS:
        mov  byte [nfill],' '
        mov  ax,[ammo]          ; the belt
        mov  di,CKSGUN+6        ; its last digit's place
        mov  ecx,3              ; ECX whole: NUMOUT's LOOP counts with all 32
        call NUMOUT
        mov  al,[hull]
        add  al,'0'             ; a digit: '0' + n
        mov  [CKSHUL+5],al
        mov  al,[msls]
        add  al,'0'
        mov  [CKSMSL+4],al
        movzx eax,word [throt]  ; per cent: 100/64 = 25/16...
        imul eax,eax,25         ; ...* 25...
        shr  eax,4              ; ...  / 16
        mov  di,CKSTHR+6
        mov  ecx,3              ; ECX whole: NUMOUT's LOOP counts with all 32
        call NUMOUT
        mov  eax,STY
        mov  ebx,STX
        mov  esi,CKSGUN
        mov  cl,PGRN
        call CKTX
        mov  cl,PGRN
        cmp  byte [hull],1      ; one hit left: red
        ja   .h
        mov  cl,PRED
.h:     mov  eax,STY+8          ; eight rows a line
        mov  ebx,STX
        mov  esi,CKSHUL
        call CKTX
        mov  eax,STY+16
        mov  ebx,STX
        mov  esi,CKSMSL
        mov  cl,PGRN
        call CKTX
        mov  eax,STY+24
        mov  ebx,STX
        mov  esi,CKSTHR
        mov  cl,PGRN
        call CKTX
        ret

; ---- CKLAMP: the plates either side - ten words, dark until they light ---------
;  In C:
;
;      void cklamp(void)
;      {
;          lit[] = { stalled ? RED : 0, abon ? AMBER : 0, lockt != NOLOCK ? GREEN : 0,
;                    pflash ? RED : 0, any missile flying ? AMBER : 0, 0, 0, 0, 0, 0 };
;          for (i = 0; i < 10; i++)
;              txt46(130 + (i % 5)*10, i < 5 ? 14 : 289, word[i], lit[i] ? lit[i] : OFF);
;      }
CKLAMP: mov  edi,CKLIT
        xor  eax,eax
        mov  [edi],eax          ; all ten dark: four, four...
        mov  [edi+4],eax
        mov  [edi+8],ax         ; ...and two
        cmp  byte [stalled],0   ; ...then each that is true
        je   .l1
        mov  byte [CKLIT],PRED
.l1:    cmp  byte [abon],0
        je   .l2
        mov  byte [CKLIT+1],PAMB
.l2:    cmp  byte [lockt],NOLOCK
        je   .l3
        mov  byte [CKLIT+2],PGRN
.l3:    cmp  byte [pflash],0
        je   .l4
        mov  byte [CKLIT+3],PRED
.l4:    xor  ebx,ebx
.ml:    cmp  byte [mact+ebx],0  ; a missile of ours in the air
        je   .mn
        mov  byte [CKLIT+4],PAMB
.mn:    inc  ebx
        cmp  ebx,NMSL
        jb   .ml
        mov  esi,CKLAMPS        ; and the ten words, in their colours
        xor  edx,edx            ; EDX = the lamp, 0..9
.w:     mov  cl,[CKLIT+edx]
        or   cl,cl
        jnz  .lit
        mov  cl,POFF            ; dark: the plate's grey
.lit:   mov  ebx,LMPLX          ; the left column...
        mov  eax,edx
        cmp  eax,5
        jb   .col
        mov  ebx,LMPRX          ; ...or, from the sixth, the right
        sub  eax,5
.col:   imul eax,eax,10         ; ten rows a lamp
        add  eax,LMPY
        push edx
        call CKTX               ; ESI ends past the word's nought: the next
        pop  edx
        inc  edx
        cmp  edx,10
        jb   .w
        ret
