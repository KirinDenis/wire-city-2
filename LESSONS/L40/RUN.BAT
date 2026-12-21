@echo off
REM ========================================================================
REM RUN.BAT - run lesson 28: friend and foe, the lock and four missiles.
REM
REM   RUN 1     LOCK: friend and foe, Enter, F3 and F4
REM   RUN       MISSILE: all of it - the island from above, SPACE takes off
REM
REM   SPACE          the gun, while it is held; after a crash, another aeroplane
REM   ENTER          the lock: on to the next aeroplane in sight, friends too
REM   BACKSPACE      a missile, at whatever is locked (MISSILE only)
REM   LEFT / RIGHT   roll
REM   DOWN / UP      pull / push
REM   1 / 3          the pedals (and 7 / 9 on the number pad)
REM   W / S          throttle up / down
REM   A              the afterburner, while it is held
REM   B              a target to practise on
REM   T, N           the letters, night
REM   F3             the eye outside, aeroplane by aeroplane
REM   F4             the eye on the locked aeroplane
REM   F5             the eye on the missile (MISSILE only)
REM   ESC            land: the host gives the machine back to DOS
REM
REM Both need real mode - no EMM386 - and HIMEM with 128 KB free; they say
REM so and stop if they have not got them.
REM ========================================================================
set P=MISSILE.EXE
if "%1"=="1" set P=LOCK.EXE
if not exist %P% goto nothing
%P%
goto end
:nothing
echo.
echo %P% is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
set P=
