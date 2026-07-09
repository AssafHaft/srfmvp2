@echo off
rem Double-click this file to rebuild playlist.json from the videos folder.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update-playlist.ps1"
echo.
pause
