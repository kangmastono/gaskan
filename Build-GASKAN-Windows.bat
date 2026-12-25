@echo off
title Build GASKAN untuk Windows
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build-GASKAN-Windows.ps1" %*
echo.
pause
