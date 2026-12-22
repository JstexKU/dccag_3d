@echo off
setlocal
if not exist "%~dp0game\dccag-core.exe" goto incomplete
if not exist "%~dp0runtime\godot.exe" goto incomplete
start "" "%~dp0runtime\godot.exe" --path "%~dp0game" %*
exit /b 0
:incomplete
echo Please extract the entire DCCAG ZIP before launching run.bat.
pause
exit /b 1
