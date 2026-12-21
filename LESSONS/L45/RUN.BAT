@echo off
REM ========================================================================
REM RUN.BAT - run lesson 2D: the aeroplanes from OBJ files.
REM
REM   SPACE          take off; the gun, while it is held
REM   LEFT / RIGHT   roll              DOWN / UP   pull / push
REM   W / S          throttle          A           the afterburner, held
REM   F3             the eye outside: each aeroplane in turn, then yours
REM   Z / X          the eye in / out, while F3 is on
REM   F4 F5          the eye: the lock, the missile
REM   ESC            land: the host gives the machine back to DOS
REM
REM FLYOBJ reads FIGHTER.OBJ ... TANKER.OBJ and their MTLs from this folder.
REM It needs real mode - no EMM386 - and HIMEM with 2208 KB free; a card
REM with VESA's 640 x 480 x 8 and a linear frame buffer (DOSBox's S3); and
REM a fast PC: cycles=200000.
REM ========================================================================
if not exist FLYOBJ.EXE goto nothing
FLYOBJ.EXE
goto end
:nothing
echo.
echo FLYOBJ.EXE is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
