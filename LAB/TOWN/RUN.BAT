@echo off
REM ========================================================================
REM RUN.BAT - run lesson 2D: the town over Da Nang.
REM
REM   SPACE          take off; the gun, while it is held
REM   LEFT / RIGHT   roll              DOWN / UP   pull / push
REM   W / S          throttle          A           the afterburner, held
REM   F3 F4 F5       the eye: the sky, the lock, the missile
REM   ESC            land: the host gives the machine back to DOS
REM
REM Da Nang is ahead and to the right of the start. FLYTOWN needs real mode -
REM no EMM386 - and HIMEM with 2208 KB free; a card with VESA's 640 x 480 x 8
REM and a linear frame buffer (DOSBox's S3); and a fast PC: cycles=200000.
REM ========================================================================
if not exist FLYTOWN.EXE goto nothing
FLYTOWN.EXE
goto end
:nothing
echo.
echo FLYTOWN.EXE is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end