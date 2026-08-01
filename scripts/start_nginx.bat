@echo off
REM start_nginx.bat - Starts the Nginx Reverse Proxy for Part 6.1A
REM Looks for nginx in tools/nginx, third_party/nginx, or system PATH
REM Returns Exit Code 0 on success, Exit Code 1 on failure.

setlocal enabledelayedexpansion

echo [INFO] Looking for Nginx executable...

set NGINX_BIN=
if exist "%~dp0..\tools\nginx\nginx.exe" (
    set "NGINX_BIN=%~dp0..\tools\nginx\nginx.exe"
) else if exist "%~dp0..\third_party\nginx\nginx.exe" (
    set "NGINX_BIN=%~dp0..\third_party\nginx\nginx.exe"
) else (
    where nginx.exe >nul 2>nul
    if !errorlevel! equ 0 (
        set NGINX_BIN=nginx.exe
    )
)

if "%NGINX_BIN%"=="" (
    echo [ERROR] nginx.exe was not found in:
    echo   - tools\nginx\
    echo   - third_party\nginx\
    echo   - PATH
    echo Please install Nginx or place it in one of the folders above.
    exit /b 1
)

echo [INFO] Found Nginx at: %NGINX_BIN%
echo [INFO] Starting Nginx using config "proxy/nginx.conf"...

cd /d "%~dp0.."
start "Nginx Reverse Proxy" "%NGINX_BIN%" -p . -c proxy/nginx.conf

if !errorlevel! neq 0 (
    echo [ERROR] Failed to start Nginx.
    exit /b 1
)

echo [SUCCESS] Nginx started successfully.
exit /b 0
