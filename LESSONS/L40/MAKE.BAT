@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 28, from inside DOS: the two steps.
REM
REM   cd LESSONS\L40
REM   MAKE
REM
REM   LOCK      friend and foe, a lock on Enter, F3 and F4 for the eye
REM   MISSILE   four missiles on Backspace, F5 for the missile's eye
REM
REM CWSDPMI first: FASM is a 32-bit program and DOS is a 16-bit system, so
REM something has to own protected mode on its behalf. With no arguments it
REM serves exactly one program and unloads itself - so once for each.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist MISSILE.ASM goto nosource

echo Assembling LOCK.ASM ...
if exist LOCK.EXE del LOCK.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE LOCK.ASM LOCK.EXE
if not exist LOCK.EXE goto failed

echo Assembling MISSILE.ASM ...
if exist MISSILE.EXE del MISSILE.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE MISSILE.ASM MISSILE.EXE
if not exist MISSILE.EXE goto failed

echo.
echo Built LOCK.EXE and MISSILE.EXE.  Type RUN to fly, RUN 1 for step 1.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L40 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo MISSILE.ASM is not here. Run MAKE from LESSONS\L40.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit
