@echo off
REM run_tls.bat - Starts both FastAPI and Nginx in TLS mode for Part 6.1A
REM Returns Exit Code 0 on success, Exit Code 1 on failure.

setlocal enabledelayedexpansion

cd /d "%~dp0.."

echo [INFO] Reading configuration from config/tls.json...
if not exist "config\tls.json" (
    echo [ERROR] config\tls.json not found.
    exit /b 1
)

REM Parse variables from config/tls.json using PowerShell (Single Source of Truth)
for /f "tokens=*" %%i in ('powershell -Command "(Get-Content config/tls.json | ConvertFrom-Json).backend_host"') do set BACKEND_HOST=%%i
for /f "tokens=*" %%i in ('powershell -Command "(Get-Content config/tls.json | ConvertFrom-Json).backend_port"') do set BACKEND_PORT=%%i
for /f "tokens=*" %%i in ('powershell -Command "(Get-Content config/tls.json | ConvertFrom-Json).listen_ip"') do set LISTEN_IP=%%i
for /f "tokens=*" %%i in ('powershell -Command "(Get-Content config/tls.json | ConvertFrom-Json).listen_port"') do set LISTEN_PORT=%%i

if "%BACKEND_HOST%"=="" set BACKEND_HOST=127.0.0.1
if "%BACKEND_PORT%"=="" set BACKEND_PORT=8000
if "%LISTEN_IP%"=="" set LISTEN_IP=0.0.0.0
if "%LISTEN_PORT%"=="" set LISTEN_PORT=443

echo [INFO] Configuration Loaded:
echo   - Backend Host: %BACKEND_HOST%
echo   - Backend Port: %BACKEND_PORT%
echo   - Listen IP:    %LISTEN_IP%
echo   - Listen Port:  %LISTEN_PORT%

REM 1. Check if FastAPI is already running
echo [INFO] Checking if FastAPI application is already running...
set FASTAPI_HEALTHY=0
curl.exe -s -f -o nul "http://%BACKEND_HOST%:%BACKEND_PORT%/health"
if !errorlevel! equ 0 (
    echo [INFO] FastAPI backend is already running and healthy.
    set FASTAPI_HEALTHY=1
) else (
    echo [INFO] FastAPI backend is not running. Starting application...
    if not exist "logs" mkdir logs
    start "FastAPI Host Backend" /b cmd /c "python -m uvicorn app.main:app --host %BACKEND_HOST% --port %BACKEND_PORT% --reload > logs/host.log 2>&1"
    
    REM 2. Wait until FastAPI returns HTTP 200
    echo [INFO] Waiting for FastAPI to become healthy...
    for /l %%x in (1, 1, 5) do (
        if !FASTAPI_HEALTHY! equ 0 (
            echo   [Attempt %%x/5] Checking http://%BACKEND_HOST%:%BACKEND_PORT%/health...
            curl.exe -s -f -o nul "http://%BACKEND_HOST%:%BACKEND_PORT%/health"
            if !errorlevel! equ 0 (
                set FASTAPI_HEALTHY=1
            ) else (
                ping 127.0.0.1 -n 3 >nul
            )
        )
    )
)

REM 3. If FastAPI not healthy: display error, stop, return Exit Code 1
if !FASTAPI_HEALTHY! equ 0 (
    echo [ERROR] FastAPI backend failed to start or return HTTP 200 within 10 seconds.
    echo [ERROR] Please check logs/host.log for details.
    exit /b 1
)
echo [SUCCESS] FastAPI backend is healthy.

REM 4. Start Nginx
echo [INFO] Starting Nginx...
call "%~dp0start_nginx.bat"
if !errorlevel! neq 0 (
    echo [ERROR] start_nginx.bat script reported failure.
    exit /b 1
)

REM 5-7. Wait until Nginx TLS health check returns HTTP 200
echo [INFO] Waiting for Nginx TLS proxy to become healthy...
set HTTPS_HEALTHY=0

REM Verify Nginx TLS certificate against our local Root CA certificate (certs/ca/ca.crt)
for /l %%x in (1, 1, 5) do (
    if !HTTPS_HEALTHY! equ 0 (
        set IP_CHECK=%LISTEN_IP%
        if "!IP_CHECK!"=="0.0.0.0" set IP_CHECK=127.0.0.1
        echo   [Attempt %%x/5] Checking https://!IP_CHECK!:%LISTEN_PORT%/health...
        curl.exe --ssl-no-revoke --cacert certs/ca/ca.crt -s -f -o nul "https://!IP_CHECK!:%LISTEN_PORT%/health"
        if !errorlevel! equ 0 (
            set HTTPS_HEALTHY=1
        ) else (
            ping 127.0.0.1 -n 3 >nul
        )
    )
)

REM 8. If HTTPS health check fails: display error, stop, return Exit Code 1
if !HTTPS_HEALTHY! equ 0 (
    echo [ERROR] Nginx reverse proxy failed to return HTTP 200 over HTTPS within 10 seconds.
    echo [ERROR] Please check proxy/logs/error.log for details.
    exit /b 1
)
echo [SUCCESS] Nginx TLS reverse proxy is healthy.

REM 9. Open Swagger UI and return Exit Code 0
set DOCS_IP=%LISTEN_IP%
if "%DOCS_IP%"=="0.0.0.0" set DOCS_IP=localhost
set DOCS_URL=https://%DOCS_IP%:%LISTEN_PORT%/docs
if "%LISTEN_PORT%"=="443" set DOCS_URL=https://%DOCS_IP%/docs

echo [INFO] Opening Swagger UI at %DOCS_URL%...
start %DOCS_URL%
exit /b 0
