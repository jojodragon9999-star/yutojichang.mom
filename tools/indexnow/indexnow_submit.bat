@echo off
chcp 65001 >nul
setlocal
:: YOUTU IndexNow Submit Wrapper (Windows PowerShell, no Python required)
:: Dry-run by default. For live submission after confirming domain & key file:
::   indexnow_submit.bat -SiteOrigin https://your-domain.com -Submit

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0indexnow_submit.ps1" %*
set EXITCODE=%ERRORLEVEL%
endlocal & exit /b %EXITCODE%
