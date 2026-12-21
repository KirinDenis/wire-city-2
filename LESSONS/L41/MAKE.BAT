@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 29, from inside DOS: the two steps.
REM
REM   cd LESSONS\L41
REM   MAKE
REM
REM   UNREAL1   real mode with 4 GB behind FS: the megabyte, DOS looking on
REM   UNREAL2   sixteen pictures above 1 MB, a flipbook on the BIOS clock
REM
REM CWSDPMI first: FASM is a 32-bit program and DOS is a 16-bit system, so
REM something has to own protected mode on its behalf. With no arguments it
REM serves exactly one program and unloads itself - so once for each.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist UNREAL2.ASM goto nosource

echo Assembling UNREAL1.ASM ...
if exist UNREAL1.COM del UNREAL1.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE UNREAL1.ASM UNREAL1.COM
if not exist UNREAL1.COM goto failed

echo Assembling UNREAL2.ASM ...
if exist UNREAL2.COM del UNREAL2.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE UNREAL2.ASM UNREAL2.COM
if not exist UNREAL2.COM goto failed

echo.
echo Built UNREAL1.COM and UNREAL2.COM.  Type RUN, or RUN 1 for step 1.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L41 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo UNREAL2.ASM is not here. Run MAKE from LESSONS\L41.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit
