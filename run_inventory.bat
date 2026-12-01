@echo off
title PC Inventory
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0inventory.ps1"
echo.
pause
