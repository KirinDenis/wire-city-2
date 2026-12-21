@echo off
REM ========================================================================
REM RUN.BAT - run lesson 2B: VESA, the linear frame buffer, 640 x 480.
REM
REM   RUN 1     VESAINFO: the card's modes - a key for more, Esc to stop
REM   RUN 2     LFB: 640 x 480, a picture rolling - Esc times a hundred copies
REM   RUN       FLY480: Da Nang in 640 x 480
REM
REM   SPACE          take off; the gun, while it is held
REM   ENTER          the lock          BACKSPACE   a missile
REM   LEFT / RIGHT   roll              DOWN / UP   pull / push
REM   W / S          throttle          A           the afterburner, held
REM   F3 F4 F5       the eye: the sky, the lock, the missile
REM   ESC            land: the host gives the machine back to DOS
REM
REM LFB and FLY480 need real mode - no EMM386 - and HIMEM: LFB 300 KB free,
REM FLY480 432 KB. And a card with VESA's 640 x 480 x 8 and a linear frame
REM buffer: DOSBox's S3 has it (machine=svga_s3). FLY480 wants a faster PC
REM than the course's other lessons: cycles=90000 or more.
REM ========================================================================
set P=FLY480.EXE
if "%1"=="1" set P=VESAINFO.COM
if "%1"=="2" set P=LFB.COM
if not exist %P% goto nothing
%P%
goto end
:nothing
echo.
echo %P% is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
set P=
