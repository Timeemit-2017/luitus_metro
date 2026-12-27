@echo off
call "%~dp0..\ExportToGodot.cmd" "%~1" collectibles
exit /b %errorlevel%
