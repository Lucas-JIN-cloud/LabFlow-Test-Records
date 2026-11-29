@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ============================================
echo  LabFlow Selenium test runner
echo ============================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run-selenium.ps1" > "%~dp0run.log" 2>&1
set CODE=%ERRORLEVEL%
type "%~dp0run.log"
echo.
echo ============================================
echo  exit code: %CODE%
echo  log saved: %~dp0run.log
echo ============================================
pause
