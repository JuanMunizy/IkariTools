@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Otimiza10.ps1"
if errorlevel 1 pause
