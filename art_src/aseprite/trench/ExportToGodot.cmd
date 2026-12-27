@echo off
call "%~dp0..\ExportToGodot.cmd" "%~1" trench
exit /b %errorlevel%
