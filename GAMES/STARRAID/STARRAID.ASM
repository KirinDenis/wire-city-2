; ============================================================================
;  STARRAID.ASM - STAR RAID: a block of raiders marches down on your gun.
;
;  Four rows of eight raiders march sideways together; at a wall the whole
;  block steps down and turns. The fewer are left, the faster they march.
;  The lowest raider of a column drops bombs. Clear the block and the next
;  one comes in lower. A bomb on the gun takes a life; a raider that reaches
;  the gun's row ends the game at once.
;
;  Keys: arrows move, Space fires, Enter plays, Esc quits to DOS.
;
;  Grown from KIT\T_ARCADE (its skeleton, loop, sound and title card kept):
;    THE STATES ([state]):  TITLE --Enter--> PLAY --lives 0--> OVER
;    --Enter after 1 s--> TITLE.  One tick (18.2 a second) = one STEP.
;  THE BLOCK: one corner (fx, fy) and a byte a raider in alive[]; raider
;  i is row i/8, column i%8, at fx + col*16, fy + row*16 - so a bullet
;  finds its raider by two shifts, no search.
;
;  /AUTO: the kit's test run - steers, fires, then takes the last lives
;  and prints PASS lines.
;  Uses: K_MEM K_VGA K_KEYS K_TIME K_MATH K_DRAW K_TEXT K_SPR K_SPK K_SB
;  K_FONT and KIT\REC\R_TITLE.ASM.
;  Build: MAKEWIN.BAT here (DOS FASM in DOSBox).  Play: RUNWIN.BAT, or RUN.
; ============================================================================
        org  100h
        include '..\..\ENGINE\E_8086.INC'

COLS    = 8                     ; raiders in a row
ROWS    = 4                     ; rows in the block
NRAID   = COLS*ROWS             ; 32 raiders
CDX     = 16                    ; a column every 16 pixels (a shift by 4)
RDY     = 16                    ; a row every 16 pixels (a shift by 4)
ENW     = 12                    ; a raider: 12 x 8
ENH     = 8
MSTEP   = 4                     ; the block's sideways step, pixels
DROP    = 6                     ; its step down at a wall, pixels
NBUL    = 2                     ; the gun's bullets in the air at once
SHIPW   = 16                    ; the gun's sprite: 16 x 8
SHIPH   = 8
SHIPY   = 186                   ; its row (fixed)
SHIPSP  = 3                     ; pixels a tick
BULW    = 2                     ; a bullet: 2 x 5
BULH    = 5
BULSP   = 7                     ; bullet speed up, pixels a tick (< RDY-ENH: none skips a row)
FIRET   = 4                     ; ticks between two shots
NBOMB   = 4                     ; the raiders' bombs at once
BOMW    = 2                     ; a bomb: 2 x 5
BOMH    = 5
BOMSP   = 3                     ; bomb speed down, pixels a tick
LIVES   = 3
CARDT   = 18                    ; the GAME OVER card ignores keys 1 s
AUTOT   = 90                    ; /AUTO: ticks of play before the end test
NSTAR   = 24                    ; the starfield
AUTOSEED = 1234                 ; /AUTO's random seed: the same game each run

ST_TITLE = 0
ST_PLAY  = 1
ST_OVER  = 2

SN_SHOT  = 0
SN_BOOM  = 1
SN_LOSE  = 2
SN_OVER  = 3
SN_START = 4

start:  call GETAUTO            ; [auto] = 1 with /AUTO
        call MEM_INIT           ; our 64K kept, the rest for DOS to give
        call VGA_ON             ; mode 13h and the back buffer
        jc   nomem
        call SB_INIT            ; CF=1: no card - the speaker plays instead
        call KEY_ON             ; our keyboard: held keys and taps
        call MTH_SEED           ; every game different...
        cmp  byte [auto],0
        je   .seed
        mov  word [mth_seed],AUTOSEED ; ...but the test always plays the same
.seed:
        mov  si,ship_t          ; text art -> compiled sprites, once
        mov  di,ship_c
        call SPR_COMPILE
        mov  si,en_t            ; six raider frames, one after the other:
        mov  di,en_c            ;  kind 0 f0 f1, kind 1 f0 f1, kind 2 f0 f1
        mov  cx,6
.comp:  call SPR_COMPILE        ; DI goes on past each frame
        add  si,2+ENW*ENH       ; the next text frame: size bytes + rows
        loop .comp
        call STARS0             ; the starfield's places
        mov  word [ttl_name],t_name ; R_TITLE's title card says OUR words
        mov  word [ttl_sub],t_sub
        mov  word [ttl_keys],t_keys
        call TIM_STEPS          ; start the step count

frame:  mov  al,SC_ESC
        call KEY_TAP            ; Esc since the last frame?
        jnz  quit
        cmp  byte [auto],0
        je   .run
        cmp  word [aplay],AUTOT ; /AUTO: played long enough?
        jae  autoend
.run:   call TIM_STEPS          ; AX = ticks gone by, 0..4
        mov  cx,ax
        jcxz .draw              ; no tick yet: draw again
.step:  call STEP               ; the rules, once a tick (keeps CX)
        loop .step
.draw:  call DRAW
        call VGA_SHOW           ; the retrace, the buffer onto the screen
        call SB_HEAL            ; the card's ring renewed (no card: nothing)
        jmp  frame

autoend:
.lose:  cmp  byte [state],ST_PLAY
        jne  .shown             ; (only a game in play has lives to take)
        call LOSELIFE           ; one life, as a bomb takes it
        jmp  .lose
.shown: call DRAW               ; the GAME OVER card, held half a second
        call VGA_SHOW
        mov  ax,9
        call TIM_WAIT

quit:   call SPK_STOP           ; the speaker silent
        call SB_DONE            ; the card silent, its DMA and IRQ as found
        call KEY_OFF            ; the BIOS gets its keyboard back
        call VGA_OFF            ; text mode 3, the buffer given back
        cmp  byte [auto],0
        je   .bye
        call REPORT             ; the PASS / FAIL lines
.bye:   mov  ax,4C00h
        int  21h

nomem:  mov  dx,t_nomem         ; no memory for the buffer: say so, leave
        mov  ah,9
        int  21h
        mov  ax,4C01h
        int  21h

; ---- STEP: one tick of the rules, by the state. Keeps every register -----
STEP:   push ax
        push bx
        push cx
        push dx
        push si
        push di
        inc  word [ticks]       ; the game's clock
        cmp  byte [auto],0
        je   .st
        call AUTOKEYS           ; /AUTO: the keys a player would press
.st:    call STARMOVE
        mov  al,[state]
        cmp  al,ST_PLAY
        je   .play
        cmp  al,ST_OVER
        je   .over
        mov  al,SC_ENTER        ; TITLE: Enter starts a game
        call KEY_TAP
        jz   .snd
        call NEWGAME
        jmp  .snd
.over:  cmp  word [cardclk],0
        je   .ok
        dec  word [cardclk]     ; the card's minimum hold, a tick less
        jmp  .snd
.ok:    mov  al,SC_ENTER
        call KEY_TAP
        jz   .snd
        mov  byte [state],ST_TITLE
        jmp  .snd
.play:  call PLAYTICK
.snd:   call SPK_TICK           ; the speaker's effect, one tick on
        pop  di
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
        ret

; ---- NEWGAME: score 0, lives full, wave 0, the first block -----------------
NEWGAME:mov  word [score],0
        mov  byte [lives],LIVES
        mov  word [wave],0
        mov  word [shipx],160-SHIPW/2
        mov  byte [state],ST_PLAY
        inc  word [plays]       ; games started (a check)
        xor  bx,bx              ; BX = slot * 2 (word arrays)
.b:     mov  word [bul_on+bx],0 ; every bullet free
        add  bx,2               ; the next slot
        cmp  bx,NBUL*2
        jb   .b
        call NEWWAVE
        mov  ax,[fx]
        mov  [chkx],ax          ; where the block began (a check)
        mov  ax,[fy]
        mov  [chky],ax
        mov  al,SN_START
        call SNDFX
        ret

; ---- NEWWAVE: a full block, lower by the wave; no bombs in the air ---------
NEWWAVE:xor  bx,bx
.a:     mov  byte [alive+bx],1  ; every raider there
        inc  bx                 ; the next raider
        cmp  bx,NRAID
        jb   .a
        mov  word [nalive],NRAID
        mov  word [fx],(320-(COLS-1)*CDX-ENW)/2 ; centred: (320-124)/2 = 98
        mov  ax,[wave]
        cmp  ax,6
        jbe  .w
        mov  ax,6               ; it comes no lower than wave 6's
.w:     mov  cl,3
        shl  ax,cl              ; 8 pixels lower a wave
        add  ax,28              ; under the score line
        mov  [fy],ax
        mov  word [fdir],MSTEP  ; marching right
        mov  word [mclk],1      ; the first step at once
        mov  byte [mframe],0
        mov  word [bombcd],20   ; a second before the first bomb
        xor  bx,bx
.c:     mov  word [bm_on+bx],0  ; no bombs
        add  bx,2               ; the next slot
        cmp  bx,NBOMB*2
        jb   .c
        ret

; ---- PLAYTICK: one tick of play -----------------------------------------
PLAYTICK:
        mov  al,SC_LF           ; the gun on the arrows
        call KEY_HELD
        jz   .p1
        sub  word [shipx],SHIPSP ; left: x -= speed
.p1:    mov  al,SC_RT
        call KEY_HELD
        jz   .p2
        add  word [shipx],SHIPSP ; right: x += speed
.p2:    mov  ax,[shipx]
        xor  bx,bx
        mov  cx,320-SHIPW
        call MTH_CLAMP          ; AX held to 0..304
        mov  [shipx],ax
        cmp  word [firecd],0    ; the gun: cooled down?
        je   .fire
        dec  word [firecd]      ; not yet: a tick less to wait
        jmp  .bul
.fire:  mov  al,SC_SPACE
        call KEY_HELD
        jz   .bul
        xor  bx,bx              ; find a free bullet
.free:  cmp  word [bul_on+bx],0
        je   .take
        add  bx,2               ; the next slot
        cmp  bx,NBUL*2
        jb   .free
        jmp  .bul               ; both in the air: no shot
.take:  mov  word [bul_on+bx],1
        mov  ax,[shipx]
        add  ax,SHIPW/2-BULW/2  ; from the gun's nose
        mov  [bul_x+bx],ax
        mov  word [bul_y+bx],SHIPY-BULH
        mov  word [firecd],FIRET
        inc  word [shots]       ; a check
        mov  al,SN_SHOT
        call SNDFX
.bul:   xor  bx,bx              ; ---- bullets fly up
.b1:    cmp  word [bul_on+bx],0
        je   .b2
        sub  word [bul_y+bx],BULSP ; y -= speed
        cmp  word [bul_y+bx],-BULH ; off the top?
        jg   .b2
        mov  word [bul_on+bx],0 ; free again
.b2:    add  bx,2               ; the next slot
        cmp  bx,NBUL*2
        jb   .b1
        call MARCH              ; the block, on its own clock
        call BOMBS              ; the raiders' bombs: dropped, falling
        call HITS               ; bullets on raiders, bombs on the gun
        cmp  byte [state],ST_PLAY
        jne  .r                 ; the game ended this tick
        cmp  word [nalive],0
        jne  .r
        inc  word [wave]        ; the block is gone: the next, lower
        call NEWWAVE
        mov  al,SN_START
        call SNDFX
.r:     ret

; ---- MARCH: every [mclk] ticks the block steps; at a wall, down and back --
MARCH:  dec  word [mclk]        ; a tick nearer the step
        jz   .go
        ret
.go:    mov  ax,[nalive]
        mov  cl,2
        shr  ax,cl              ; alive / 4: 32 left -> 8 ticks...
        inc  ax                 ; ...+1: 9 ticks a step; 1 left -> every tick
        mov  [mclk],ax
        xor  byte [mframe],1    ; the raiders' legs move with each step
        call SPAN               ; AX = the leftmost alive x, DX = the rightmost end
        mov  bx,[fdir]
        or   bx,bx
        js   .left
        add  dx,bx              ; marching right: where its right end would be
        cmp  dx,320
        jg   .down              ; past the wall: down instead
        jmp  .side
.left:  add  ax,bx              ; marching left: where its left end would be
        js   .down              ; past x 0: down instead
.side:  add  [fx],bx            ; the step sideways
        ret
.down:  add  word [fy],DROP     ; the step down
        neg  word [fdir]        ; and the other way from now on
        call LOWEST             ; AX = the lowest alive raider's bottom y
        cmp  ax,SHIPY
        jl   .r
        mov  byte [lives],1     ; they reached the gun's row: the game ends
        call LOSELIFE
.r:     ret

; SPAN: AX = x of the leftmost alive column, DX = x past the rightmost one
SPAN:   push bx
        push cx
        mov  ax,COLS            ; leftmost column found so far (none)
        mov  dx,-1              ; rightmost column found so far (none)
        xor  bx,bx              ; BX = raider index
.s:     cmp  byte [alive+bx],0
        je   .n
        mov  cx,bx
        and  cx,COLS-1          ; its column: index % 8
        cmp  cx,ax
        jge  .rt
        mov  ax,cx              ; further left than any so far
.rt:    cmp  cx,dx
        jle  .n
        mov  dx,cx              ; further right than any so far
.n:     inc  bx                 ; the next raider
        cmp  bx,NRAID
        jb   .s
        mov  cl,4
        shl  ax,cl              ; column -> pixels: * CDX (16)
        add  ax,[fx]            ; the left end on the screen
        shl  dx,cl              ; the right column -> pixels: * CDX
        add  dx,[fx]
        add  dx,ENW             ; and past its width
        pop  cx
        pop  bx
        ret

; LOWEST: AX = the bottom y of the lowest alive raider (fy if none)
LOWEST: push bx
        push cx
        mov  ax,[fy]            ; none alive: the block's top
        mov  bx,NRAID-1         ; from the last raider back
.s:     cmp  byte [alive+bx],0
        jne  .f
        dec  bx                 ; the one before
        jns  .s
        jmp  .r
.f:     mov  cl,3
        shr  bx,cl              ; its row: index / 8
        mov  cl,4
        shl  bx,cl              ; row -> pixels: * RDY (16)
        add  ax,bx              ; fy + row * 16
        add  ax,ENH             ; its bottom
.r:     pop  cx
        pop  bx
        ret

; ---- BOMBS: a new bomb when the clock says, then all of them fall ---------
BOMBS:  cmp  word [bombcd],0
        je   .drop
        dec  word [bombcd]      ; a tick less before the next bomb
        jmp  .fall
.drop:  mov  ax,COLS
        call MTH_RANGE          ; AX = a column, 0..7
        mov  bx,(ROWS-1)*COLS   ; from the bottom row up
        add  bx,ax              ; BX = that column's bottom raider
.up:    cmp  byte [alive+bx],0
        jne  .found
        sub  bx,COLS            ; the raider above
        jns  .up
        jmp  .fall              ; the column is empty: try next tick
.found: xor  si,si              ; a free bomb slot?
.fr:    cmp  word [bm_on+si],0
        je   .take
        add  si,2               ; the next slot
        cmp  si,NBOMB*2
        jb   .fr
        jmp  .fall              ; all in the air: no bomb
.take:  mov  word [bm_on+si],1
        mov  ax,bx
        and  ax,COLS-1          ; the column
        mov  cl,4
        shl  ax,cl              ; * CDX
        add  ax,[fx]
        add  ax,ENW/2-BOMW/2    ; from the raider's middle
        mov  [bm_x+si],ax
        mov  ax,bx
        mov  cl,3
        shr  ax,cl              ; the row: index / 8
        mov  cl,4
        shl  ax,cl              ; * RDY
        add  ax,[fy]
        add  ax,ENH             ; under the raider
        mov  [bm_y+si],ax
        mov  ax,14
        call MTH_RANGE          ; 0..13
        add  ax,6               ; 6..19 ticks to the next bomb
        mov  [bombcd],ax
.fall:  xor  bx,bx
.f1:    cmp  word [bm_on+bx],0
        je   .f2
        add  word [bm_y+bx],BOMSP ; y += speed
        cmp  word [bm_y+bx],200 ; off the bottom?
        jl   .f2
        mov  word [bm_on+bx],0  ; free again
.f2:    add  bx,2               ; the next slot
        cmp  bx,NBOMB*2
        jb   .f1
        ret

; ---- HITS: a bullet finds its raider by shifts; bombs against the gun -----
HITS:   xor  bx,bx              ; BX = bullet * 2
.bu:    cmp  word [bul_on+bx],0
        je   .nb
        mov  ax,[bul_x+bx]
        add  ax,BULW/2          ; the bullet's middle
        sub  ax,[fx]            ; across the block
        jl   .nb                ; left of it
        cmp  ax,COLS*CDX
        jge  .nb                ; right of it
        mov  cx,ax
        and  cx,CDX-1           ; where in its column's 16 pixels
        cmp  cx,ENW
        jae  .nb                ; in the gap between two raiders
        mov  cl,4
        shr  ax,cl              ; AX = the column, x / 16
        mov  dx,[bul_y+bx]
        sub  dx,[fy]            ; down the block
        jl   .nb                ; above it
        cmp  dx,ROWS*RDY
        jge  .nb                ; below it
        mov  cx,dx
        and  cx,RDY-1           ; where in its row's 16 pixels
        cmp  cx,ENH
        jae  .nb                ; in the gap between two rows
        mov  cl,4
        shr  dx,cl              ; DX = the row, y / 16
        mov  di,dx              ; DI = the row (for its points)
        mov  cl,3
        shl  dx,cl              ; row * 8
        add  dx,ax              ; + column = the raider's index
        mov  si,dx
        cmp  byte [alive+si],0
        je   .nb                ; that place is empty: the bullet flies on
        mov  byte [alive+si],0  ; the raider is gone
        dec  word [nalive]      ; one fewer
        mov  word [bul_on+bx],0 ; the bullet is spent
        shl  di,1               ; the row -> a word index
        mov  ax,[rowpts+di]
        add  [score],ax         ; its row's points
        inc  word [hits]        ; a check
        mov  al,SN_BOOM
        call SNDFX
.nb:    add  bx,2               ; the next bullet
        cmp  bx,NBUL*2
        jb   .bu
        mov  ax,[shipx]         ; box B = the gun
        mov  [boxb],ax
        mov  word [boxb+2],SHIPY
        mov  word [boxb+4],SHIPW
        mov  word [boxb+6],SHIPH
        xor  bx,bx              ; BX = bomb * 2
.bm:    cmp  word [bm_on+bx],0
        je   .nm
        mov  ax,[bm_x+bx]
        mov  [boxa],ax          ; box A = this bomb
        mov  ax,[bm_y+bx]
        mov  [boxa+2],ax
        mov  word [boxa+4],BOMW
        mov  word [boxa+6],BOMH
        call HITAB              ; CF = 1 they overlap
        jnc  .nm
        call CLEARBOMBS         ; a hit: the sky cleared for the next life
        call LOSELIFE
        ret
.nm:    add  bx,2               ; the next bomb
        cmp  bx,NBOMB*2
        jb   .bm
        ret
; HITAB: CF = 1 if boxa and boxb overlap (SPR_HIT on our two boxes)
HITAB:  push si
        push di
        mov  si,boxa
        mov  di,boxb
        call SPR_HIT
        pop  di
        pop  si
        ret
CLEARBOMBS:
        push bx
        xor  bx,bx
.c:     mov  word [bm_on+bx],0
        add  bx,2               ; the next slot
        cmp  bx,NBOMB*2
        jb   .c
        mov  word [bombcd],18   ; a second's quiet
        pop  bx
        ret

; ---- LOSELIFE: one life less; none left -> the GAME OVER card ------------
LOSELIFE:
        push ax
        cmp  byte [state],ST_PLAY
        jne  .r                 ; only a game in play can lose one
        dec  byte [lives]       ; one fewer
        mov  al,SN_LOSE
        jnz  .snd
        mov  byte [state],ST_OVER ; the last one: the card
        mov  word [cardclk],CARDT
        mov  ax,[score]
        cmp  ax,[hiscore]
        jbe  .o
        mov  [hiscore],ax       ; a new best, kept while the program runs
.o:     mov  al,SN_OVER
.snd:   call SNDFX
.r:     pop  ax
        ret

; ---- SNDFX: sound AL (SN_...) on the card if it answered, else speaker --
SNDFX:  push ax
        push bx
        mov  bl,al
        xor  bh,bh              ; BX = the sound's row
        inc  word [sndcnt]      ; a check
        cmp  byte [sb_ok],0
        je   .spk
        mov  al,[sn_sbx+bx]
        call SB_FX              ; mixed into the card's ring
        jmp  .r
.spk:   mov  al,[sn_spx+bx]
        call SPK_FX             ; the speaker, by priority
.r:     pop  bx
        pop  ax
        ret
sn_sbx  db SBX_SHOOT, SBX_BOOM,  SBX_HIT, SBX_LOSE, SBX_COIN
sn_spx  db SPX_SHOOT, SPX_BOOM,  SPX_HIT, SPX_OVER, SPX_POWER

; ---- AUTOKEYS (/AUTO only): press what a player would, into the tables --
AUTOKEYS:
        mov  byte [key_held+SC_LF],0
        mov  byte [key_held+SC_RT],0
        mov  byte [key_held+SC_SPACE],0
        cmp  byte [state],ST_PLAY
        je   .play
        cmp  word [ticks],5     ; the title shown 5 ticks: Enter
        jb   .r
        mov  byte [key_hit+SC_ENTER],1
        ret
.play:  inc  word [aplay]       ; ticks played (the run's length)
        mov  byte [key_held+SC_SPACE],1 ; fire all the time
        mov  bx,NRAID-1         ; aim under the last alive raider
.f:     cmp  byte [alive+bx],0
        jne  .got
        dec  bx                 ; the one before
        jns  .f
        ret
.got:   mov  cx,bx
        and  cx,COLS-1          ; its column
        mov  ax,cx
        mov  cl,4
        shl  ax,cl              ; * CDX
        add  ax,[fx]
        add  ax,ENW/2           ; its middle
        mov  cx,[shipx]
        add  cx,SHIPW/2         ; the gun's middle
        sub  ax,cx              ; AX = how far the target is across
        cmp  ax,-2
        jge  .rt
        mov  byte [key_held+SC_LF],1 ; it is to the left
.rt:    cmp  ax,2
        jle  .r
        mov  byte [key_held+SC_RT],1 ; it is to the right
.r:     ret

; ---- the starfield: NSTAR dots falling at 1 or 2 pixels a tick ----------
STARS0: xor  bx,bx
.s:     mov  ax,320
        call MTH_RANGE
        mov  [st_x+bx],ax       ; x 0..319
        mov  ax,200
        call MTH_RANGE
        mov  [st_y+bx],ax       ; y 0..199
        add  bx,2               ; the next star
        cmp  bx,NSTAR*2
        jb   .s
        ret
STARMOVE:
        xor  bx,bx
.s:     mov  ax,bx
        and  ax,2               ; every other star...
        shr  ax,1               ; ...0 or 1
        inc  ax                 ; speed 1 or 2: near ones faster
        add  ax,[st_y+bx]       ; y += speed
        cmp  ax,200
        jb   .k
        sub  ax,200             ; off the bottom: round to the top
.k:     mov  [st_y+bx],ax
        add  bx,2               ; the next star
        cmp  bx,NSTAR*2
        jb   .s
        ret

; ---- DRAW: the picture into the back buffer ------------------------------
DRAW:   push es
        mov  es,[vga_buf]       ; ES = the buffer, 320 bytes a row
        xor  al,al
        call VGA_CLS            ; black space
        xor  bx,bx
.st:    mov  ax,[st_x+bx]       ; the stars
        mov  di,bx
        and  di,2               ; near (2) or far (0)?
        mov  cl,8
        add  cl,[st_c+di]       ; grey 8 far, white 15 near
        mov  [drw_col],cl
        push bx
        mov  bx,[st_y+bx]
        call DRW_PIXEL
        pop  bx
        add  bx,2               ; the next star
        cmp  bx,NSTAR*2
        jb   .st
        cmp  byte [state],ST_TITLE
        je   .title
        call DRAWWORLD
        cmp  byte [state],ST_OVER
        jne  .x
        mov  al,FNT_LFIRE       ; GAME OVER over the frozen world
        call FNT_LOOK
        mov  si,t_over
        mov  bx,160             ; centred on x 160
        mov  dx,66              ; its top
        call FNT_CENTER
        mov  al,FNT_LSUB        ; BEST, 8x8 x2 smooth, ringed
        call FNT_LOOK
        mov  si,t_best
        mov  bx,104
        mov  dx,112
        call FNT_PUT            ; BX = past the word
        mov  al,FNT_LSCORE      ; the best in bold ringed digits, x2
        call FNT_LOOK
        mov  byte [fnt_scale],2
        mov  byte [fnt_smooth],1
        mov  ax,[hiscore]
        mov  cl,5               ; five digits: 00120
        add  bx,8               ; a gap after BEST
        mov  dx,113
        call FNT_NUMZ           ; the best this session
        jmp  .x
.title: call TIM_TICK           ; AX = the tick: PRESS ENTER blinks by it
        call TTLCARD            ; R_TITLE: the name, the keys, PRESS ENTER
.x:     pop  es
        ret

; DRAWWORLD: the block, bullets, bombs, the ground, the gun, the score line
DRAWWORLD:
        xor  di,di              ; DI = raider index
.en:    cmp  byte [alive+di],0
        je   .ne
        mov  bx,di
        mov  cl,3
        shr  bx,cl              ; BX = its row, index / 8
        mov  al,[rowkind+bx]    ; the row's kind 0..2
        xor  ah,ah
        shl  ax,1               ; two frames a kind
        add  al,[mframe]        ; + the frame the march is on
        mov  si,en_c
        call SPR_NTH            ; SI = that frame
        mov  cl,4
        shl  bx,cl              ; row * RDY
        mov  dx,bx
        add  dx,[fy]            ; DX = its y
        mov  bx,di
        and  bx,COLS-1          ; its column
        shl  bx,cl              ; * CDX
        add  bx,[fx]            ; BX = its x
        call SPR_DRAW
.ne:    inc  di                 ; the next raider
        cmp  di,NRAID
        jb   .en
        mov  byte [drw_col],14  ; bullets: yellow bars
        xor  si,si
.bu:    cmp  word [bul_on+si],0
        je   .nb
        mov  ax,[bul_x+si]
        mov  bx,[bul_y+si]
        mov  cx,BULW
        mov  dx,BULH
        call DRW_RECT
.nb:    add  si,2               ; the next bullet
        cmp  si,NBUL*2
        jb   .bu
        xor  si,si              ; bombs: red, with a white-hot tip
.bm:    cmp  word [bm_on+si],0
        je   .nm
        mov  byte [drw_col],12
        mov  ax,[bm_x+si]
        mov  bx,[bm_y+si]
        mov  cx,BOMW
        mov  dx,BOMH-1
        call DRW_RECT
        mov  byte [drw_col],15
        add  bx,BOMH-1          ; the bottom row
        mov  dx,1
        call DRW_RECT
.nm:    add  si,2               ; the next bomb
        cmp  si,NBOMB*2
        jb   .bm
        mov  byte [drw_col],2   ; the ground under the gun
        xor  ax,ax
        mov  bx,SHIPY+SHIPH+2
        mov  cx,320
        mov  dx,1
        call DRW_RECT
        mov  si,ship_c
        mov  bx,[shipx]
        mov  dx,SHIPY
        call SPR_DRAW
        mov  ax,[score]         ; the score line: R_TITLE's TTLHUD
        mov  cx,[hiscore]
        mov  dl,[lives]
        call TTLHUD
        ret

; ---- REPORT (/AUTO): the checks, on DOS's output -------------------------
REPORT: mov  si,c_play          ; Enter on the title started a game
        cmp  word [plays],0
        call PF
        mov  si,c_shot          ; Space fired
        cmp  word [shots],0
        call PF
        mov  ax,[fx]            ; the block marched off where it began
        cmp  ax,[chkx]
        jne  .mv
        mov  ax,[fy]
        cmp  ax,[chky]
.mv:    mov  si,c_move
        call PF
        mov  si,c_hit           ; bullets found raiders
        cmp  word [hits],0
        call PF
        mov  si,c_score         ; ...and the score went up
        cmp  word [score],0
        call PF
        mov  si,c_over          ; the lives ran out: GAME OVER
        call PFZ
        mov  si,c_snd           ; sounds were asked for
        cmp  word [sndcnt],0
        call PF
        mov  si,t_scorep
        call TXT_DOSZ
        mov  ax,[score]
        call TXT_DOSNUM
        call TXT_DOSCR
        ret
PF:     mov  dx,t_pass
        jne  .s
        mov  dx,t_fail
.s:     call TXT_DOS
        call TXT_DOSZ           ; the check's words
        call TXT_DOSCR
        ret
PFZ:    mov  dx,t_fail
        cmp  byte [state],ST_OVER
        jne  .s
        cmp  byte [lives],0
        jne  .s
        mov  ax,[score]
        cmp  ax,[hiscore]
        jne  .s
        mov  dx,t_pass
.s:     call TXT_DOS
        call TXT_DOSZ
        call TXT_DOSCR
        ret

; ---- GETAUTO: [auto] = 1 if the command line holds /AUTO -----------------
GETAUTO:mov  si,81h
        xor  ch,ch
        mov  cl,[80h]           ; the command line's length
.s:     jcxz .no
        lodsb
        dec  cx                 ; one character read
        cmp  al,'/'
        jne  .s
        cmp  cx,4
        jb   .no
        mov  ax,[si]
        and  ax,0DFDFh          ; upper case
        cmp  ax,'AU'
        jne  .s
        mov  ax,[si+2]
        and  ax,0DFDFh
        cmp  ax,'TO'
        jne  .s
        mov  byte [auto],1
.no:    ret

; ---- the pictures (text art: '.' see-through, 0..F the 16 BIOS colours) --
ship_t  db SHIPW,SHIPH          ; the gun
        db '.......FF.......'
        db '.......77.......'
        db '......7997......'
        db '.....799997.....'
        db '..77799BB99777..'
        db '.79999999999997.'
        db '7999999999999997'
        db '7777777777777777'
en_t:                           ; kind 0, the top row: an eye drone
        db ENW,ENH
        db '....BBBB....'
        db '..BB3333BB..'
        db '.B33FFFF33B.'
        db 'B33F1111F33B'
        db 'B33F1111F33B'
        db '.B33FFFF33B.'
        db '..BB3333BB..'
        db '.B..B..B..B.'
        db ENW,ENH
        db '....BBBB....'
        db '..BB3333BB..'
        db '.B33FFFF33B.'
        db 'B33F11F1F33B'
        db 'B33F1111F33B'
        db '.B33FFFF33B.'
        db '..BB3333BB..'
        db '..B..BB..B..'
        db ENW,ENH              ; kind 1: a bat, wings down then up
        db 'D..........D'
        db 'DD...55...DD'
        db 'DDD.5555.DDD'
        db '.DDD5E5EDDD.'
        db '..DD5555DD..'
        db '...D5555D...'
        db '....5..5....'
        db '............'
        db ENW,ENH
        db '............'
        db '.....55.....'
        db 'DDD.5555.DDD'
        db 'DDDD5E5EDDDD'
        db '.DDD5555DDD.'
        db '..D.5555.D..'
        db '....5..5....'
        db '............'
        db ENW,ENH              ; kind 2: a beetle, legs one way then the other
        db '..6......6..'
        db '...6....6...'
        db '..22222222..'
        db '.2AA2AA2AA2.'
        db '.2AAAAAAAA2.'
        db '.22AA22AA22.'
        db '6..2....2..6'
        db '.6........6.'
        db ENW,ENH
        db '..6......6..'
        db '...6....6...'
        db '..22222222..'
        db '.2AA2AA2AA2.'
        db '.2AAAAAAAA2.'
        db '.22AA22AA22.'
        db '.6.2....2.6.'
        db '6..........6'
rowkind db 0,1,2,2              ; the kind of each row
rowpts  dw 30,20,10,10          ; the points of each row

; ---- the game's state -----------------------------------------------------
state   db ST_TITLE
lives   db 0
mframe  db 0                    ; the march's frame, 0 or 1
score   dw 0
hiscore dw 0
wave    dw 0                    ; blocks cleared this game
shipx   dw 0
firecd  dw 0
ticks   dw 0
cardclk dw 0
fx      dw 0                    ; the block's corner, pixels (signed)
fy      dw 0
fdir    dw 0                    ; +MSTEP right, -MSTEP left
mclk    dw 0                    ; ticks to the next march step
nalive  dw 0                    ; raiders left
bombcd  dw 0                    ; ticks to the next bomb
alive   db NRAID dup(0)         ; 1 = the raider is there
bul_on  dw NBUL dup(0)          ; the gun's bullets: 1 = flying
bul_x   dw NBUL dup(0)
bul_y   dw NBUL dup(0)
bm_on   dw NBOMB dup(0)         ; the bombs: 1 = falling
bm_x    dw NBOMB dup(0)
bm_y    dw NBOMB dup(0)
st_x    dw NSTAR dup(0)
st_y    dw NSTAR dup(0)
st_c    db 0,0,7,0              ; star shade added to 8: far 8, near 15
boxa    dw 0,0,0,0              ; SPR_HIT's two boxes: x, y, w, h
boxb    dw 0,0,0,0
; /AUTO and its checks
auto    db 0
aplay   dw 0
plays   dw 0
shots   dw 0
hits    dw 0
sndcnt  dw 0
chkx    dw 0
chky    dw 0
; the words
t_name  db 'STAR RAID',0
t_sub   db 'hold the line',0
t_keys  db 'Arrows',0,'move',0
        db 'Space',0,'fire',0
        db 'Enter',0,'play',0
        db 'Esc',0,'quit',0
        db 0
t_over  db 'GAME OVER',0
t_best  db 'BEST',0
t_pass  db 'PASS STARRAID $'
t_fail  db 'FAIL STARRAID $'
c_play  db 'Enter on the title card started a game',0
c_shot  db 'Space fired bullets',0
c_move  db 'the block marched',0
c_hit   db 'bullets found raiders by their column and row',0
c_score db 'the score went up by the hits',0
c_over  db 'the lives ran out: GAME OVER card, best score kept',0
c_snd   db 'sound effects were asked for',0
t_scorep db '  final score ',0
t_nomem db 'Not enough memory for the screen buffer.',13,10,'$'
ship_c  db 2+SHIPW*SHIPH dup(0) ; the compiled sprites
en_c    db 6*(2+ENW*ENH) dup(0)

        include '..\..\KIT\LIB\K_MEM.INC'
        include '..\..\KIT\LIB\K_VGA.INC'
        include '..\..\KIT\LIB\K_KEYS.INC'
        include '..\..\KIT\LIB\K_TIME.INC'
        include '..\..\KIT\LIB\K_MATH.INC'
        include '..\..\KIT\LIB\K_DRAW.INC'
        include '..\..\KIT\LIB\K_TEXT.INC'
        include '..\..\KIT\LIB\K_SPR.INC'
        include '..\..\KIT\LIB\K_SPK.INC'
        include '..\..\KIT\LIB\K_SB.INC'
        include '..\..\KIT\LIB\K_FONT.INC'
        include '..\..\KIT\REC\R_TITLE.ASM'
