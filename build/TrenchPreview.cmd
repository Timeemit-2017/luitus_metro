@echo off
setlocal
if not defined GODOT set "GODOT=D:\Godot\Godot_v4.6.3-stable_win64.exe"
if not exist "%GODOT%" (
  echo Open metro\project.godot and run scenes\trench_preview.tscn with F6.
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0..\metro" res://scenes/trench_preview.tscn
