@echo off
REM ============================================================================
REM RUNWIN.BAT - play STAR RAID from Windows: opens DOSBox and starts the game.
REM Inside DOS the equivalent is simply RUN, in this folder.
REM ============================================================================
cd /d %~dp0..\..
if exist LOCAL.BAT call .\LOCAL.BAT
if "%DOSBOX%"=="" set DOSBOX=dosbox.exe
if not exist GAMES\STARRAID\STARRAID.COM goto missing
"%DOSBOX%" -noautoexec -c "mount c %CD%" -c "c:" -c "cd GAMES\STARRAID" -c "STARRAID.COM" -c "exit"
goto end
:missing
echo GAMES\STARRAID\STARRAID.COM is not built. Build it with MAKEWIN.BAT in this folder.
:end