@echo off
REM generate_certs.bat - Certificate Generation & TLS Certificate Management for Part 6.2
REM Returns Exit Code 0 on success, Exit Code 1 on failure.

setlocal enabledelayedexpansion

cd /d "%~dp0.."

echo =====================================================================
echo Generic Payment Host Simulator - Certificate Generation (Part 6.2)
echo =====================================================================

REM 1. OpenSSL Detection
echo [INFO] Searching for OpenSSL...
set OPENSSL_BIN=
where openssl.exe >nul 2>nul
if !errorlevel! equ 0 (
    set OPENSSL_BIN=openssl.exe
) else if exist "C:\Program Files\Git\usr\bin\openssl.exe" (
    set "OPENSSL_BIN=C:\Program Files\Git\usr\bin\openssl.exe"
) else if exist "C:\Program Files\Git\mingw64\bin\openssl.exe" (
    set "OPENSSL_BIN=C:\Program Files\Git\mingw64\bin\openssl.exe"
)

if "%OPENSSL_BIN%"=="" (
    echo [ERROR] OpenSSL was not found in PATH or Git directories.
    echo Please install OpenSSL or Git for Windows.
    exit /b 1
)

REM 2. Validate and display OpenSSL version
for /f "tokens=*" %%v in ('"%OPENSSL_BIN%" version') do set OPENSSL_VER_STR=%%v
echo [INFO] Found OpenSSL: !OPENSSL_VER_STR!

powershell -Command "if ('!OPENSSL_VER_STR!' -match 'OpenSSL\s+(\d+\.\d+\.\d+)') { $v = [version]$Matches[1]; if ($v -lt [version]'1.1.1') { write-warning 'OpenSSL version is older than 1.1.1. It is recommended to upgrade OpenSSL for modern cipher support.' } } else { write-warning 'Could not parse OpenSSL version number.' }"

REM 3. Check if certificates exist and prompt Overwrite / Skip / Backup
set CERTS_EXIST=0
if exist "certs\ca\ca.key" if exist "certs\ca\ca.crt" if exist "certs\server\server.key" if exist "certs\server\server.crt" (
    set CERTS_EXIST=1
)

if !CERTS_EXIST! equ 1 (
    echo [WARNING] Certificates already exist.
    echo Please choose an option:
    echo   [O] Overwrite existing certificates
    echo   [S] Skip certificate generation
    echo   [B] Backup existing certificates and generate new ones
    choice /c OSB /m "Select action:"
    if !errorlevel! equ 3 goto action_backup
    if !errorlevel! equ 2 goto action_skip
    if !errorlevel! equ 1 goto action_overwrite
)
goto do_generate

:action_backup
set TIMESTAMP=%date:~10,4%%date:~4,2%%date:~7,2%_%time:~0,2%%time:~3,2%%time:~6,2%
set TIMESTAMP=%TIMESTAMP: =0%
set BACKUP_DIR=certs_backup_!TIMESTAMP!
echo [INFO] Backing up existing certs folder to !BACKUP_DIR!...
mkdir "!BACKUP_DIR!"
xcopy /e /y certs "!BACKUP_DIR!\" >nul
goto do_overwrite

:action_skip
echo [INFO] Skipping certificate generation.
goto validate_existing

:action_overwrite
:do_overwrite
echo [INFO] Preparing to overwrite existing certificates...
goto do_generate

:do_generate
echo [INFO] Generating new certificates...
if not exist "certs\ca" mkdir "certs\ca"
if not exist "certs\server" mkdir "certs\server"

REM 3. Generate Local Root CA
echo [INFO] Generating Local Root CA Private Key...
"%OPENSSL_BIN%" genrsa -out certs/ca/ca.key 4096
if !errorlevel! neq 0 (
    echo [ERROR] Failed to generate Root CA Private Key.
    exit /b 1
)

echo [INFO] Generating Root CA Self-Signed Certificate (10 years)...
"%OPENSSL_BIN%" req -x509 -new -nodes -key certs/ca/ca.key -sha256 -days 3650 -out certs/ca/ca.crt -subj "/CN=Generic Payment Host Local Root CA/O=Generic Payment Host/C=US"
if !errorlevel! neq 0 (
    echo [ERROR] Failed to generate Root CA Certificate.
    exit /b 1
)

REM 4. Generate Server Certificates
echo [INFO] Generating Server Private Key...
"%OPENSSL_BIN%" genrsa -out certs/server/server.key 2048
if !errorlevel! neq 0 (
    echo [ERROR] Failed to generate Server Private Key.
    exit /b 1
)

echo [INFO] Generating Server CSR...
"%OPENSSL_BIN%" req -new -key certs/server/server.key -out certs/server/server.csr -subj "/CN=localhost/O=Generic Payment Host Server/C=US"
if !errorlevel! neq 0 (
    echo [ERROR] Failed to generate Server CSR.
    exit /b 1
)

REM 5. CA Serial Handling & signing certificate
if not exist "certs\ca\ca.srl" (
    echo [INFO] Initializing CA serial file ca.srl...
    set SIGN_SERIAL_FLAG=-CAcreateserial
) else (
    echo [INFO] Using existing CA serial file ca.srl...
    set SIGN_SERIAL_FLAG=-CAserial certs/ca/ca.srl
)

echo [INFO] Signing Server Certificate with SAN entries (365 days)...
"%OPENSSL_BIN%" x509 -req -in certs/server/server.csr -CA certs/ca/ca.crt -CAkey certs/ca/ca.key !SIGN_SERIAL_FLAG! -out certs/server/server.crt -days 365 -sha256 -extfile certs/server/server_ext.cnf
if !errorlevel! neq 0 (
    echo [ERROR] Failed to sign Server Certificate.
    exit /b 1
)

echo [SUCCESS] Certificate generation complete.
goto validate_existing

:validate_existing
echo =====================================================================
echo Validating Certificates...
echo =====================================================================

REM 7. Check file existence
if not exist "certs\ca\ca.key" ( echo [ERROR] ca.key missing & exit /b 1 )
if not exist "certs\ca\ca.crt" ( echo [ERROR] ca.crt missing & exit /b 1 )
if not exist "certs\server\server.key" ( echo [ERROR] server.key missing & exit /b 1 )
if not exist "certs\server\server.crt" ( echo [ERROR] server.crt missing & exit /b 1 )

REM Verify chain
echo [INFO] Verifying certificate chain...
"%OPENSSL_BIN%" verify -CAfile certs/ca/ca.crt certs/server/server.crt >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Certificate chain verification failed.
    exit /b 1
)
echo [SUCCESS] Certificate chain verified successfully.

REM Verify key matches certificate
echo [INFO] Matching certificate and private key moduli...
powershell -Command "$certMod = (& '%OPENSSL_BIN%' x509 -noout -modulus -in certs/server/server.crt); $keyMod = (& '%OPENSSL_BIN%' rsa -noout -modulus -in certs/server/server.key); if ($certMod -eq $keyMod) { exit 0 } else { exit 1 }"
if !errorlevel! neq 0 (
    echo [ERROR] Private key modulus does not match certificate modulus.
    exit /b 1
)
echo [SUCCESS] Private key matches certificate modulus.

REM Verify certificate validity dates
echo [INFO] Verifying validity period...
"%OPENSSL_BIN%" x509 -checkend 0 -noout -in certs/server/server.crt >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Certificate has expired or is not yet valid.
    exit /b 1
)
echo [SUCCESS] Certificate is currently valid.

REM 8. Print Certificate Summary
echo =====================================================================
echo Certificate Summary
echo =====================================================================
for /f "tokens=*" %%i in ('"%OPENSSL_BIN%" x509 -noout -subject -in certs/server/server.crt') do echo Subject: %%i
for /f "tokens=*" %%i in ('"%OPENSSL_BIN%" x509 -noout -issuer -in certs/server/server.crt') do echo Issuer:  %%i
for /f "tokens=*" %%i in ('"%OPENSSL_BIN%" x509 -noout -dates -in certs/server/server.crt') do (
    echo %%i
)
echo SAN Entries:
"%OPENSSL_BIN%" x509 -noout -ext subjectAltName -in certs/server/server.crt

REM 6. Reload Nginx configuration if running
echo =====================================================================
echo Process Management
echo =====================================================================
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

tasklist /fi "IMAGENAME eq nginx.exe" 2>nul | findstr /i "nginx.exe" >nul 2>&1
if !errorlevel! equ 0 (
    if not "%NGINX_BIN%"=="" (
        echo [INFO] Nginx is running. Reloading configuration...
        "%NGINX_BIN%" -p . -c proxy/nginx.conf -s reload
        if !errorlevel! equ 0 (
            echo [SUCCESS] Nginx configuration reloaded successfully.
        ) else (
            echo [WARNING] Nginx reload failed.
        )
    ) else (
        echo [WARNING] Nginx process is active, but Nginx binary not found. Could not reload config.
    )
) else (
    echo [INFO] Nginx is not running. Configuration reload skipped.
)

echo [SUCCESS] generate_certs.bat execution completed successfully.
exit /b 0
