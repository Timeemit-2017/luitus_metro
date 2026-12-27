@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0..\..\.." || exit /b 1
set "exe=%ASEPRITE_EXE%"
if not defined exe (
  for %%I in ("D:\SteamLibrary\steamapps\common\Aseprite\Aseprite.exe" "%ProgramFiles%\Aseprite\Aseprite.exe" "%ProgramFiles(x86)%\Steam\steamapps\common\Aseprite\Aseprite.exe") do (
    if not defined exe if exist "%%~I" set "exe=%%~I"
  )
)
if not defined exe set "exe=aseprite.exe"
"%exe%" --batch --script "art_src/aseprite/shop/export_frames.lua"
set "result=%errorlevel%"
popd
if /i not "%~1"=="--no-pause" pause
exit /b %result%
