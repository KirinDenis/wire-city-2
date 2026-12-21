; ============================================================================
;  VESAINFO.ASM - Lesson 2B, step 1. WHAT THE CARD OFFERS: the VESA BIOS
;  asked for its modes, and every graphics mode it has written out.
;
;      FASM VESAINFO.ASM VESAINFO.COM
;
;  Mode 13h is the VGA's: 320 x 200, 256 colours, at A000h. Every mode above
;  it belongs to a card, and every card numbers its modes its own way - so a
;  program does not guess a number, it ASKS. The VESA BIOS Extension (VBE)
;  answers through INT 10h with AH = 4Fh:
;
;      4F00h   the card: its name, its VBE version, its memory, and a LIST
;              of the mode numbers it has, ending with FFFFh
;      4F01h   one mode: its width, height, bits a pixel, the bytes a line
;              takes in the card's memory, and where that memory is
;
;  This step writes the list out, graphics modes only. A mode the card can
;  show as one flat block of memory - a LINEAR FRAME BUFFER - shows its
;  number with 4000h added (the bit that asks for it) and the address the
;  block sits at. The line marked "<- this lesson" is the one step 2 sets:
;  640 x 480, 256 colours.
;
;  PITCH, BytesPerScanLine: how far apart two lines are in the card's
;  memory. It may be MORE than the width - Max Muster's example under
;  lesson 29 is 640 x 480 with 1024 bytes a line - and the rest of each line
;  is memory nobody sees. Step 2 steps by the pitch, never by the width.
;
;  Owlos - legacy software modernization - https://owlos.sk
; ============================================================================
format binary as 'com'
        org  100h

        jmp  Boot               ; over the data and the routines

; ---- the text ---------------------------------------------------------------
CrLf    db 13, 10, '$'
TNoVbe  db 'This card has no VESA BIOS: 4F00h was not answered.', 13, 10, '$'
TCard   db 'THE CARD   $'
TVbe    db 'VBE        $'
TMem    db 'MEMORY     $'
TKB     db ' KB', 13, 10, '$'
THead   db 13, 10, 'MODE   WIDTH x HEIGHT x BITS   PITCH   FRAME BUFFER', 13, 10, '$'
TX      db ' x $'
TLfb    db '   at $'
TBank   db '   banked only, at A000h$'
TOurs   db '  <- this lesson$'
TMore   db '-- a key for more, Esc to stop --$'
TBack   db 13, '                                 ', 13, '$'
TCount1 db 13, 10, '$'
TCount2 db ' graphics modes. $'
TFound  db '640 x 480 x 8 with a linear frame buffer: mode $'
TNone   db '640 x 480 x 8 with a linear frame buffer: NOT offered.', 13, 10, '$'

; ---- what the BIOS fills in -------------------------------------------------
ListPtr dd 0                    ; the mode list: offset, then segment
Lines   db 0                    ; lines on the screen since the last pause
Count   dw 0                    ; graphics modes listed
Ours    dw 0                    ; the 640 x 480 x 8 LFB mode, 4000h added
Digits  db 6 dup (0)            ; a number, its digits right to left

; ============================================================================
;  Say - print the $-ended text at DX.
; ============================================================================
Say:    mov  ah, 9              ; DOS: print a string
        int  21h
        ret

; ============================================================================
;  PutChr - print the letter in AL.
; ============================================================================
PutChr:    push ax
        push dx
        mov  dl, al
        mov  ah, 2              ; DOS: print one letter
        int  21h
        pop  dx
        pop  ax
        ret

; ============================================================================
;  PutDec - print AX as a decimal number, right-aligned in BL places.
; ============================================================================
PutDec:    pusha
        mov  cx, 0              ; CX = how many digits so far
        mov  si, 10             ; the base
.split: xor  dx, dx             ; DX:AX = the number
        div  si                 ; AX = number / 10, DX = the last digit
        add  dl, '0'            ; the digit as a letter
        mov  di, cx
        mov  [Digits+di], dl
        inc  cx                 ; one more digit
        or   ax, ax
        jnz  .split
.pad:   cmp  bl, cl             ; places left over in front?
        jbe  .out
        mov  al, ' '
        call PutChr
        dec  bl                 ; one place fewer to fill
        jmp  .pad
.out:   mov  di, cx
        dec  di                 ; DI = the first digit, stored last
        mov  al, [Digits+di]
        call PutChr
        loop .out
        popa
        ret

; ============================================================================
;  PutHex - print the low CL nibbles of EAX in hexadecimal, top nibble first.
; ============================================================================
PutHex:    pushad
        movzx cx, cl            ; CX = nibbles to print
        mov  dx, cx
        shl  dx, 2              ; DX = 4 bits a nibble: the bits to print
        neg  dl
        add  dl, 32             ; DL = 32 - bits: the bits above them
        xchg cl, dl
        shl  eax, cl            ; the top nibble to print is now on top
        xchg cl, dl
.nib:   rol  eax, 4             ; the top nibble into the bottom four bits
        push eax
        and  al, 0Fh            ; AL = 0..15
        add  al, '0'            ; '0'..'9'
        cmp  al, '9'
        jbe  .put
        add  al, 'A' - '9' - 1  ; 10..15 -> 'A'..'F'
.put:   call PutChr
        pop  eax
        loop .nib
        popad
        ret

; ============================================================================
;  Boot - ask the card, then each of its modes.
; ============================================================================
Boot:   mov  dword [VbeInfo], 'VBE2'    ; "answer as VBE 2": the longer form
        mov  di, VbeInfo                ; ES:DI = where the answer goes
        mov  ax, 4F00h                  ; VBE: tell me about the card
        int  10h
        cmp  ax, 004Fh                  ; 4Fh = understood, 00h = done
        je   Card
        mov  dx, TNoVbe
        call Say
        jmp  Quit

        ; ---- the card: its name, its version, its memory --------------------
Card:   mov  dx, TCard
        call Say
        lfs  si, dword [VbeInfo+06h]          ; FS:SI = the card's name, 0-ended
.name:  mov  al, [fs:si]
        or   al, al
        jz   .named
        call PutChr
        inc  si                         ; the next letter
        jmp  .name
.named: mov  dx, CrLf
        call Say

        mov  dx, TVbe
        call Say
        movzx ax, byte [VbeInfo+05h]    ; the major version
        mov  bl, 1
        call PutDec
        mov  al, '.'
        call PutChr
        movzx ax, byte [VbeInfo+04h]    ; the minor version
        call PutDec
        mov  dx, CrLf
        call Say

        mov  dx, TMem
        call Say
        mov  ax, word [VbeInfo+12h]          ; memory in blocks of 64 KB
        shl  ax, 6                      ; * 64: in KB
        mov  bl, 1
        call PutDec
        mov  dx, TKB
        call Say

        mov  eax, dword [VbeInfo+0Eh]         ; the list's far address
        mov  [ListPtr], eax
        mov  dx, THead
        call Say
        mov  byte [Lines], 6            ; the lines printed above

        ; ---- the list: a word a mode, FFFFh at its end ----------------------
Next:   lfs  si, [ListPtr]              ; FS:SI = the next number in the list
        mov  cx, [fs:si]                ; CX = the mode
        cmp  cx, 0FFFFh                 ; the end of the list?
        je   Done
        add  word [ListPtr], 2          ; a word further, for next time

        push cx
        mov  di, ModeInfo               ; ES:DI = where the answer goes
        mov  ax, 4F01h                  ; VBE: tell me about mode CX
        int  10h
        pop  cx
        cmp  ax, 004Fh
        jne  Next                       ; a number the card will not explain
        test byte [ModeInfo+00h], 10h   ; attributes bit 4: a graphics mode?
        jz   Next
        test byte [ModeInfo+00h], 01h   ; bit 0: this monitor can show it?
        jz   Next

        ; ---- one line: the number, the size, the pitch, the memory ----------
        inc  word [Count]               ; one more graphics mode
        mov  ax, cx                     ; the number...
        test byte [ModeInfo+00h], 80h   ; bit 7: a linear frame buffer?
        jz   .num
        or   ax, 4000h                  ; ...with the bit that asks for it
.num:   mov  cl, 4
        call PutHex
        mov  bl, 9
        mov  ax, word [ModeInfo+12h]         ; the width in pixels
        call PutDec
        mov  dx, TX
        call Say
        mov  bl, 6
        mov  ax, word [ModeInfo+14h]         ; the height in pixels
        call PutDec
        mov  dx, TX
        call Say
        movzx ax, byte [ModeInfo+19h]   ; the bits a pixel
        mov  bl, 2
        call PutDec
        mov  bl, 8
        mov  ax, word [ModeInfo+10h]         ; the pitch: bytes a line
        call PutDec

        test byte [ModeInfo+00h], 80h
        jz   .bank
        mov  dx, TLfb
        call Say
        mov  eax, dword [ModeInfo+28h]        ; where the frame buffer is
        mov  cl, 8
        call PutHex
        jmp  .ours
.bank:  mov  dx, TBank
        call Say
        jmp  .eol

        ; ---- the one this lesson sets ---------------------------------------
.ours:  cmp  word [ModeInfo+12h], 640
        jne  .eol
        cmp  word [ModeInfo+14h], 480
        jne  .eol
        cmp  byte [ModeInfo+19h], 8
        jne  .eol
        cmp  word [Ours], 0             ; the first one found is the one
        jne  .eol
        lfs  si, [ListPtr]
        mov  ax, [fs:si-2]              ; the number again
        or   ax, 4000h                  ; with the linear frame buffer bit
        mov  [Ours], ax
        mov  dx, TOurs
        call Say

.eol:   mov  dx, CrLf
        call Say
        inc  byte [Lines]               ; one more line on the screen
        cmp  byte [Lines], 23           ; a screen full?
        jb   Next
        mov  dx, TMore
        call Say
        xor  ah, ah                     ; BIOS: wait for a key
        int  16h
        cmp  al, 27                     ; Esc?
        je   Quit
        mov  dx, TBack                  ; rub the question out
        call Say
        mov  byte [Lines], 0
        jmp  Next

        ; ---- the count, and the mode step 2 will set ------------------------
Done:   mov  dx, TCount1
        call Say
        mov  ax, [Count]
        mov  bl, 1
        call PutDec
        mov  dx, TCount2
        call Say
        cmp  word [Ours], 0
        je   .none
        mov  dx, TFound
        call Say
        mov  ax, [Ours]
        mov  cl, 4
        call PutHex
        mov  dx, CrLf
        call Say
        jmp  Quit
.none:  mov  dx, TNone
        call Say

Quit:   mov  ax, 4C00h                  ; DOS: end the program
        int  21h

; ---- the answers: 512 bytes for the card, 256 for a mode ---------------------
VbeInfo  rb 512
ModeInfo rb 256
