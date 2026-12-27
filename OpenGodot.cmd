@echo off
setlocal
set "GODOT=D:\Godot\Godot_v4.6.3-stable_win64.exe"
if exist "%GODOT%" (
  start "" "%GODOT%" --editor --path "%~dp0metro"
) else (
  echo Open metro\project.godot with Godot 4.6.3.
  pause
)
