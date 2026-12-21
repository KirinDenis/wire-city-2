; ---- THE HANGAR'S FILES: ten of them - each type's OBJ and its MTL, HNames
;  - read by DOS 16K at a time and moved by HIMEM into our block, HANGOFF
;  bytes in, past the glass, the tables and the world. The host does not
;  look inside them: they go up AS THEY ARE ON THE DISK, letters and all,
;  and the game reads the letters (PLANEG.INC). Each file starts on a
;  sixteen-byte boundary from HRAW on; where it went, and how long it is,
;  goes into HDir, and HDir goes up last, to the hangar's first bytes.
;  A file that is not here has a length of nought: that type keeps its old
;  table. One that will not fit, the same.
;  HIMEM's move (function 0Bh) takes DS:SI = a list: the length (a double
;  word, even); from - a handle, nought for ordinary memory, and an offset,
;  for ordinary memory segment:offset; to - a handle and an offset.
        push es
        mov  dword [TPos], HRAW     ; TPos = where the next file goes
        mov  word [HNum], 0         ; HNum = the file, 0..9
.hf:    mov  bx, [HNum]
        shl  bx, 3                  ; BX = its line in HDir: 8 bytes
        mov  dword [HDir+bx], 0     ; nowhere yet...
        mov  dword [HDir+bx+4], 0   ; ...and nothing long
        mov  ax, [HNum]
        mov  dx, 13
        mul  dx                     ; AX = its name's place: 13 bytes a name
        add  ax, HNames
        mov  dx, ax                 ; DS:DX = the name
        mov  ax, 3D00h              ; open, to read
        int  21h
        jc   .hnext                 ; not here: a length of nought
        mov  [TFh], ax
        mov  eax, [TPos]
        mov  [HDir+bx], eax         ; it starts here
.trd:   mov  bx, [TFh]
        mov  dx, TBuf
        mov  cx, 16384
        mov  ah, 3Fh                ; read up to 16K
        int  21h
        jc   .hbad
        test ax, ax
        jz   .tclose                ; the end of the file
        mov  [TGot], ax
        movzx eax, ax
        add  eax, [TPos]
        cmp  eax, HRAWEND           ; would it run past the files' room?
        ja   .hbad
        mov  ax, [TGot]
        inc  ax
        and  ax, 0FFFEh             ; HIMEM moves an even count
        mov  word [XMove], ax
        mov  word [XMove+2], 0
        mov  word [XMove+4], 0      ; from ordinary memory...
        mov  word [XMove+6], TBuf
        mov  word [XMove+8], ds     ;  ...host:TBuf
        mov  ax, [Handle]
        mov  word [XMove+10], ax    ; to our block...
        mov  eax, [TPos]
        add  eax, HANGOFF
        mov  dword [XMove+12], eax  ;  ...this far in
        mov  si, XMove
        mov  ah, 0Bh
        call dword [Xms]
        cmp  ax, 1
        jne  .hbad
        movzx eax, word [TGot]
        add  [TPos], eax            ; the next 16K goes after it
        mov  bx, [HNum]
        shl  bx, 3
        add  [HDir+bx+4], eax       ; and the file is that much longer
        cmp  word [TGot], 16384     ; a whole 16K? There may be more
        je   .trd
        jmp  .tclose
.hbad:  mov  bx, [HNum]             ; broken, or too big: as if it were not here
        shl  bx, 3
        mov  dword [HDir+bx+4], 0
.tclose:
        mov  bx, [TFh]
        mov  ah, 3Eh                ; close
        int  21h
        mov  eax, [TPos]
        add  eax, 15
        and  eax, not 15            ; the next file on a sixteen-byte boundary
        mov  [TPos], eax
.hnext: inc  word [HNum]
        cmp  word [HNum], HNFILE    ; all ten?
        jb   .hf
        ; ---- HDir to the hangar's first bytes: where the game will look ----
        mov  word [XMove], HNFILE*8
        mov  word [XMove+2], 0
        mov  word [XMove+4], 0
        mov  word [XMove+6], HDir
        mov  word [XMove+8], ds
        mov  ax, [Handle]
        mov  word [XMove+10], ax
        mov  dword [XMove+12], HANGOFF
        mov  si, XMove
        mov  ah, 0Bh
        call dword [Xms]
        cmp  ax, 1
        jne  .hnone
        mov  ax, game
        mov  es, ax
        mov  byte [es:HangOn], 1    ; the game will read them
.hnone: pop  es
