@echo off
REM ========================================================================
REM RUN.BAT - run lesson 2A: real land, the light on it, real numbers.
REM
REM   RUN 1     MAP: Da Nang, drawn as the island was
REM   RUN 2     LIGHT: the sun on it, triangles and Gouraud
REM   RUN       REAL: all of it, with a jet's real numbers
REM
REM   SPACE          take off; the gun, while it is held
REM   ENTER          the lock          BACKSPACE   a missile
REM   LEFT / RIGHT   roll              DOWN / UP   pull / push
REM   W / S          throttle          A           the afterburner, held
REM   F3 F4 F5       the eye: the sky, the lock, the missile
REM   ESC            land: the host gives the machine back to DOS
REM
REM DANANG.MAP must be in this folder. All three need real mode - no EMM386
REM - and HIMEM with 128 KB free; they say so and stop if they have not.
REM ========================================================================
set P=REAL.EXE
if "%1"=="1" set P=MAP.EXE
if "%1"=="2" set P=LIGHT.EXE
if not exist %P% goto nothing
%P%
goto end
:nothing
echo.
echo %P% is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
set P=
