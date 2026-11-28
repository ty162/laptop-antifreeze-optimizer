@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Optimize_Laptop_AntiFreeze.ps1"
if errorlevel 1 pause
