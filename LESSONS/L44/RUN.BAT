@echo off
REM ========================================================================
REM RUN.BAT - run lesson 2C: a Wavefront OBJ file, read with DOS.
REM
REM   RUN 1     CUBE1: CUBE.OBJ - the corners and the faces
REM   RUN 2     CUBE2: COLOUR.OBJ and COLOUR.MTL - the materials
REM   RUN       CUBE3: DICE.OBJ, DICE.MTL and DICE.BMP - the picture
REM
REM Each prints the tables it read, waits for a key, then turns the model
REM in 640 x 480. Any of them takes another file:  CUBE3 MY.OBJ
REM
REM   W              the wire, and each corner's number
REM   SPACE          stop turning, or go on
REM   UP / DOWN      nearer, further
REM   ESC            back to DOS
REM
REM They need real mode - no EMM386 - HIMEM with 300 KB free, and a card
REM with VESA's 640 x 480 x 8 and a linear frame buffer: DOSBox's S3 has it
REM (machine=svga_s3).
REM ========================================================================
set P=CUBE3.COM
if "%1"=="1" set P=CUBE1.COM
if "%1"=="2" set P=CUBE2.COM
if not exist %P% goto nothing
%P%
goto end
:nothing
echo.
echo %P% is not built yet. Type MAKE first - this course ships the
echo source and the assembler, never the program.
:end
set P=
