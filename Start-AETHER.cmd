@echo off
setlocal
title AETHER Observatory 2.3-preview
pushd "%~dp0" || exit /b 1
if not exist "observatory.tscn" goto missing
if not exist "assets\nasa\horizons.json" goto missing
set "engine=%GODOT4%"
if defined engine if exist "%engine%" goto launch
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if exist "%engine%" goto launch
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if exist "%engine%" goto launch
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64_console.exe"
if exist "%engine%" goto launch
echo Set GODOT4 to the full path of your Godot 4.8 executable or open project.godot in this folder and press F5.
goto failed
:missing
echo Missing AETHER source or Horizons data. Check that this folder contains the full Solar System 2.3-preview checkout.
goto failed
:launch
echo AETHER Observatory 2.3-preview
echo Loading source from "%CD%"
"%engine%" --headless --path . --import
if errorlevel 1 goto failed
if /I "%~1"=="benchmark" (
    "%engine%" --path . res://tools/benchmark.tscn
) else if /I "%~1"=="cinema" (
    "%engine%" --path . -- --cinema
) else if /I "%~1"=="adaptive" (
    "%engine%" --path . -- --adaptive
) else if /I "%~1"=="manual" (
    "%engine%" --path . -- --manual
) else (
    "%engine%" --path .
)
if errorlevel 1 goto failed
popd
exit /b 0
:failed
popd
pause
exit /b 1
