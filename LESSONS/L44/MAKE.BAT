@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2C, from inside DOS: the three steps.
REM
REM   cd LESSONS\L44
REM   MAKE
REM
REM   CUBE1   CUBE.OBJ's two tables, v and f, printed - then the cube turning
REM   CUBE2   COLOUR.OBJ and its COLOUR.MTL: a material on every face
REM   CUBE3   DICE.OBJ, DICE.MTL and DICE.BMP: a picture on every face
REM
REM The programs read the models when they run, not when they are built:
REM change a .OBJ or a .MTL and run again - nothing to assemble.
REM DICE.BMP is made by TOOLS\DiceBmp - see TOOLS\DiceBmp\Program.cs.
REM
REM CWSDPMI first: FASM is a 32-bit program and DOS is a 16-bit system, so
REM something has to own protected mode on its behalf. With no arguments it
REM serves exactly one program and unloads itself - so once for each.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist CUBE3.ASM goto nosource

echo Assembling CUBE1.ASM ...
if exist CUBE1.COM del CUBE1.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE CUBE1.ASM CUBE1.COM
if not exist CUBE1.COM goto failed

echo Assembling CUBE2.ASM ...
if exist CUBE2.COM del CUBE2.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE CUBE2.ASM CUBE2.COM
if not exist CUBE2.COM goto failed

echo Assembling CUBE3.ASM ...
if exist CUBE3.COM del CUBE3.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE CUBE3.ASM CUBE3.COM
if not exist CUBE3.COM goto failed

echo.
echo Built CUBE1.COM, CUBE2.COM and CUBE3.COM.  Type RUN, or RUN 1 / RUN 2.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L44 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo CUBE3.ASM is not here. Run MAKE from LESSONS\L44.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit
