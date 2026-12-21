@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2E, from inside DOS.
REM
REM   cd LESSONS\L46
REM   MAKE
REM
REM   FLYCKP  lesson 2D's flight, in OWL FLY III's cockpit
REM
REM FLYCKP reads DANANG.MAP, the five aeroplanes' .OBJ and .MTL files and the
REM cockpit's COCKPIT.BMP from this folder when it runs; TOOLS\PlaneGen
REM makes the aeroplanes, TOOLS\SkinBmp the cockpit.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist FLYCKP.ASM goto nosource

echo Assembling FLYCKP.ASM ...
if exist FLYCKP.EXE del FLYCKP.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE FLYCKP.ASM FLYCKP.EXE
if not exist FLYCKP.EXE goto failed

echo.
echo Built FLYCKP.EXE.  Type RUN.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L46 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo FLYCKP.ASM is not here. Run MAKE from LESSONS\L46.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit