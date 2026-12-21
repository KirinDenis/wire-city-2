@echo off
REM ============================================================================
REM MAKE.BAT - assemble lesson 2B, from inside DOS: the three steps.
REM
REM   cd LESSONS\L43
REM   MAKE
REM
REM   VESAINFO  what the card offers: VESA's list of modes, each written out
REM   LFB       640 x 480 set by its size, a picture copied in by the pitch
REM   FLY480    lesson 2A's flight over Da Nang, in 640 x 480
REM
REM FLY480 reads DANANG.MAP from this folder. It is made from open data by
REM TOOLS\RealMap - see TOOLS\RealMap\Program.cs.
REM
REM CWSDPMI first: FASM is a 32-bit program and DOS is a 16-bit system, so
REM something has to own protected mode on its behalf. With no arguments it
REM serves exactly one program and unloads itself - so once for each.
REM
REM   MAKE EXIT   assembles and then closes DOSBox - for MAKEWIN.BAT.
REM ============================================================================
if not exist ..\..\TOOLS\FASM\FASM.EXE goto nofasm
if not exist FLY480.ASM goto nosource

echo Assembling VESAINFO.ASM ...
if exist VESAINFO.COM del VESAINFO.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE VESAINFO.ASM VESAINFO.COM
if not exist VESAINFO.COM goto failed

echo Assembling LFB.ASM ...
if exist LFB.COM del LFB.COM
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE LFB.ASM LFB.COM
if not exist LFB.COM goto failed

echo Assembling FLY480.ASM ...
if exist FLY480.EXE del FLY480.EXE
..\..\TOOLS\CWSDPMI\CWSDPMI.EXE
..\..\TOOLS\FASM\FASM.EXE FLY480.ASM FLY480.EXE
if not exist FLY480.EXE goto failed

echo.
echo Built VESAINFO.COM, LFB.COM and FLY480.EXE.  Type RUN, or RUN 1 / RUN 2.
goto end

:nofasm
echo.
echo Cannot find ..\..\TOOLS\FASM\FASM.EXE
echo Run MAKE from the lesson folder - cd LESSONS\L43 - and make sure you
echo mounted the whole repository, not just this directory.
goto end

:nosource
echo.
echo FLY480.ASM is not here. Run MAKE from LESSONS\L43.
goto end

:failed
echo.
echo Assembly failed - the reason is printed just above. The program was not
echo written, so nothing was overwritten with a broken build.
:end
if "%1"=="EXIT" exit
