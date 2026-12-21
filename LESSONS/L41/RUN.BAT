@echo off
REM ========================================================================
REM RUN.BAT - run lesson 29: unreal mode, Max Muster's trick.
REM
REM   RUN 1     UNREAL1: the megabyte above the first, written in real mode
REM   RUN       UNREAL2: sixteen pictures above 1 MB - a key to begin,
REM             SPACE stops and starts them, ESC goes back to DOS
REM
REM Both need real mode - no EMM386 - and HIMEM with a megabyte free; they
REM say so and stop if they have not got them.
REM ========================================================================
set P=UNREAL2.COM
if "%1"=="1" set P=UNREAL1.COM
if not exist %P% goto nothing
%P%
goto end
:nothing
echo.
echo %P% is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
set P=
