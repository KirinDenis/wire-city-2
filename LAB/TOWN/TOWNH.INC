; ---- THE TOWN: CITIES.BIN, read by DOS 16K at a time and moved by HIMEM into
;  our block, TOWNOFF bytes in - past the glass, the tables and the world.
;  No file, or one that does not fit: no town, and the game flies on.
;  HIMEM's move (function 0Bh) takes DS:SI = a list: the length (a double
;  word, even); from - a handle, nought for ordinary memory, and an offset,
;  for ordinary memory segment:offset; to - a handle and an offset.
        push es
        mov  dx, TownName       ; DS:DX = 'CITIES.BIN'
        mov  ax, 3D00h
        int  21h
        jc   .tnone
        mov  [TFh], ax
        mov  dword [TPos], 0
.trd:   mov  bx, [TFh]
        mov  dx, TBuf
        mov  cx, 16384
        mov  ah, 3Fh            ; read up to 16K
        int  21h
        jc   .tclose
        test ax, ax
        jz   .tdone
        mov  [TGot], ax
        inc  ax
        and  ax, 0FFFEh         ; HIMEM moves an even count
        mov  word [XMove], ax
        mov  word [XMove+2], 0
        mov  word [XMove+4], 0  ; from ordinary memory...
        mov  word [XMove+6], TBuf
        mov  word [XMove+8], ds ;  ...host:TBuf
        mov  ax, [Handle]
        mov  word [XMove+10], ax    ; to our block...
        mov  eax, [TPos]
        add  eax, TOWNOFF
        mov  dword [XMove+12], eax  ;  ...this far in
        mov  si, XMove
        mov  ah, 0Bh
        call dword [Xms]
        cmp  ax, 1
        jne  .tclose
        movzx eax, word [TGot]
        add  [TPos], eax
        cmp  dword [TPos], TWORK    ; past where the frame's table starts?
        ja   .tclose
        cmp  word [TGot], 16384
        je   .trd
.tdone: mov  ax, game
        mov  es, ax
        mov  byte [es:TownOn], 1    ; the game will draw it
.tclose:
        mov  bx, [TFh]
        mov  ah, 3Eh
        int  21h
.tnone: pop  es
