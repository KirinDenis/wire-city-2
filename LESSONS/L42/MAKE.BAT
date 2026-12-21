@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2A, from inside DOS: the three steps.
REM
REM   cd LESSONS\L42
REM   MAKE
REM
REM   MAP     real land: Da Nang from DANANG.MAP, as the island was drawn
REM   LIGHT   the sun on it: triangles and Gouraud's shading
REM   REAL    a jet's real numbers: speed, turn, air, gun, missiles
REM
REM All three read DANANG.MAP from this folder. It is made from open data by
REM TOOLS\RealMap - see TOOLS\RealMap\Program.cs.
REM
REM CWSDPMI first: FASM is a 32-bit program and DOS is a 16-bit system, so
REM something has to own protected mode on its behalf. With no arguments it
REM serves exactly one program and unloads itself - so once for each.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist REAL.ASM goto nosource

echo Assembling MAP.ASM ...
if exist MAP.EXE del MAP.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE MAP.ASM MAP.EXE
if not exist MAP.EXE goto failed

echo Assembling LIGHT.ASM ...
if exist LIGHT.EXE del LIGHT.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE LIGHT.ASM LIGHT.EXE
if not exist LIGHT.EXE goto failed

echo Assembling REAL.ASM ...
if exist REAL.EXE del REAL.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE REAL.ASM REAL.EXE
if not exist REAL.EXE goto failed

echo.
echo Built MAP.EXE, LIGHT.EXE and REAL.EXE.  Type RUN, or RUN 1 / RUN 2.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L42 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo REAL.ASM is not here. Run MAKE from LESSONS\L42.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit
