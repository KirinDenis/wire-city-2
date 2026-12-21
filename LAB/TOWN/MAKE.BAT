@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2D, from inside DOS.
REM
REM   cd LESSONS\L45
REM   MAKE
REM
REM   FLYTOWN   lesson 2B's flight over Da Nang, with the town in it
REM
REM FLYTOWN reads DANANG.MAP and TOWN.BIN from this folder. TOWN.BIN is made
REM by TOOLS\TownGen, with the town's OBJ, MTL and BMP files.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist FLYTOWN.ASM goto nosource

echo Assembling FLYTOWN.ASM ...
if exist FLYTOWN.EXE del FLYTOWN.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE FLYTOWN.ASM FLYTOWN.EXE
if not exist FLYTOWN.EXE goto failed

echo.
echo Built FLYTOWN.EXE.  Type RUN.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L45 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo FLYTOWN.ASM is not here. Run MAKE from LESSONS\L45.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit