@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2D, from inside DOS.
REM
REM   cd LESSONS\L45
REM   MAKE
REM
REM   FLYOBJ    lesson 2B's flight over Da Nang, its aeroplanes from OBJ files
REM
REM FLYOBJ reads DANANG.MAP and the five aeroplanes' .OBJ and .MTL files from
REM this folder when it runs; TOOLS\PlaneGen makes them, or Blender does.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist FLYOBJ.ASM goto nosource

echo Assembling FLYOBJ.ASM ...
if exist FLYOBJ.EXE del FLYOBJ.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE FLYOBJ.ASM FLYOBJ.EXE
if not exist FLYOBJ.EXE goto failed

echo.
echo Built FLYOBJ.EXE.  Type RUN.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L45 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo FLYOBJ.ASM is not here. Run MAKE from LESSONS\L45.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit