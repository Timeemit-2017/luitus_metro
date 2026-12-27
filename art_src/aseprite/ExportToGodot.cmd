@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0..\.." || exit /b 1
set "exe=%ASEPRITE_EXE%"
if not defined exe (
  for %%I in ("D:\SteamLibrary\steamapps\common\Aseprite\Aseprite.exe" "%ProgramFiles%\Aseprite\Aseprite.exe" "%ProgramFiles(x86)%\Steam\steamapps\common\Aseprite\Aseprite.exe") do (
    if not defined exe if exist "%%~I" set "exe=%%~I"
  )
)
if not defined exe for %%I in (aseprite.exe) do set "exe=%%~$PATH:I"
set "result=1"
if not exist "%exe%" (
  echo Aseprite not found. Set ASEPRITE_EXE to the full path of Aseprite.exe.
  goto end
)
set "outfit=driver"
set "script=art_src/aseprite/export.lua"
if /I "%~2"=="trench" set "outfit=trench"
if /I "%~2"=="collectibles" (
  set "outfit=collectibles"
  set "script=art_src/aseprite/collectibles/export.lua"
)
echo Exporting %outfit%...
"%exe%" --batch --script-param outfit=%outfit% --script "%script%"
set "result=%ERRORLEVEL%"
:end
popd
if not "%result%"=="0" echo Export failed. Check the message above.
if /I not "%~1"=="--no-pause" pause
exit /b %result%
