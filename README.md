# Generic Payment Host Simulator v1 - Part 1

## Install
```bash
pip install -r requirements.txt
```

## Run HTTP Mode
```bash
python -m uvicorn app.main:app --reload
```
- **Swagger**: `http://127.0.0.1:8000/docs`
- **Default Login**:
  - Username: `admin`
  - Password: `admin123`

---

## Architecture

The Generic Payment Host Simulator is designed with a strict separation between transport/security protocols and core payment processing business logic. FastAPI handles the application business logic, while Nginx terminates security configurations (TLS/HTTPS and future mTLS).

### Database Replaceability
The database layer is designed to remain completely replaceable in the future. It starts with SQLite for simple setup, but is structured to allow migration to enterprise databases (e.g., PostgreSQL, MySQL) without modifying the main application architecture.

### Connection Flow Diagram

```
  ┌─────────────┐
  │ Android POS │
  └──────┬──────┘
         │
         ▼
  ┌─────────────┐
  │  RTOS POS   │
  └──────┬──────┘
         │
         ▼
 ┌───────────────────────┐
 │   Cloudflare Tunnel   │
 └───────────┬───────────┘
             │
             ▼
 ┌───────────────────────┐
 │ Nginx (Reverse Proxy) │
 └───────────┬───────────┘
             │
             ▼
 ┌───────────────────────┐
 │    FastAPI Host API   │
 └───────────┬───────────┘
             │
             ▼
 ┌───────────────────────┐
 │  SQLite Database      │
 └───────────┬───────────┘
             │ (Future)
             ▼
 ┌───────────────────────┐
 │  PostgreSQL / MySQL   │
 └───────────────────────┘
```

---

## Folder Structure

The project directory includes additional infrastructure files for TLS integration:

```
├── certs/
│   ├── ca/                 # Certificate Authority certificates (future mTLS)
│   └── server/             # Server SSL certificates and keys
├── config/
│   ├── config.json         # Core payment host settings
│   ├── server.json         # Active server runtime settings (HTTP, TLS, etc.)
│   └── tls.json            # TLS ports, IP, and cert path settings
├── proxy/
│   ├── nginx.conf          # Static production-ready Nginx configuration
│   ├── logs/               # Nginx access and error logs
│   └── README.md           # Documentation for the Nginx proxy
├── scripts/
│   ├── run_tls.bat         # Starts FastAPI + Nginx, runs 9-step health checks
│   ├── start_nginx.bat     # Helper script to launch Nginx
│   └── generate_certs.bat  # Placeholder script for Part 6.2 certificate generation
```

---

## Transport Modes

### 1. HTTP Mode (Default Development)
FastAPI runs directly on the local machine and handles requests without TLS.
- **Access**: `http://localhost:8000`

### 2. TLS Mode (HTTPS Reverse Proxy)
Nginx listens on port `443` over HTTPS, terminates the SSL connection using the server certificate, and forwards requests to FastAPI running locally on port `8000`.
- **Pre-requisite**: Certificates placed in `certs/server/` or PATH-accessible `nginx.exe`.
- **Command**: `scripts\run_tls.bat`
- **Access**: When `listen_ip` is `0.0.0.0`, access via `https://localhost:<listen_port>/docs` (or `https://127.0.0.1:<listen_port>/docs`). Otherwise, access via `https://<listen_ip>:<listen_port>/docs`.

### 3. Future mTLS Mode
Nginx will perform both TLS termination and client certificate verification before forwarding requests to the FastAPI backend, securing terminal-to-host communication.

---

## Startup Sequence (run_tls.bat)

When running the simulator in TLS mode, the startup script executes the following exact sequence:
1. **Start FastAPI**: Launches uvicorn on the host/port defined in `config/tls.json` and redirects outputs to `logs/host.log`.
2. **FastAPI Health Polling**: Polls the FastAPI health endpoint `http://<backend_host>:<backend_port>/health` every 2 seconds for up to 10 seconds.
3. **FastAPI Check**: If FastAPI does not return HTTP 200 within 10 seconds, startup terminates with exit code 1.
4. **Start Nginx**: Locates Nginx in `tools/nginx`, `third_party/nginx`, or system PATH and starts it.
5. **Nginx Health Polling**: Polls Nginx TLS health endpoint `https://<listen_ip>:<listen_port>/health` every 2 seconds for up to 10 seconds.
   * *Note: When the configured listen address is 0.0.0.0 (bind to all interfaces), the health check must be performed against https://127.0.0.1:<listen_port>/health (or https://localhost:<listen_port>/health), because 0.0.0.0 is a bind address and is not a valid client destination. Certificate verification is temporarily bypassed ONLY during Part 6.1A because placeholder certificates are intentionally used. This bypass behavior MUST be removed in Part 6.2 after real certificates are generated.*
6. **Nginx Check**: If the HTTPS health check fails after 10 seconds, startup terminates with exit code 1.
7. **Complete**: Opens the Swagger UI (when `listen_ip` is `0.0.0.0`, it opens `https://localhost:<listen_port>/docs`; otherwise, it opens `https://<listen_ip>:<listen_port>/docs`) and returns exit code 0.

---

## TLS Certificate Management (Part 6.2)

For local development and HTTPS testing, a local Public Key Infrastructure (PKI) is used to generate self-signed certificates.

### Certificate Hierarchy

```
   ┌──────────────────────────────────────────────┐
   │        Local Root CA Certificate             │
   │      (certs/ca/ca.crt, 4096-bit RSA)         │
   │               Valid: 10 Years                │
   └──────────────────────┬───────────────────────┘
                          │ (Signs)
                          ▼
   ┌──────────────────────────────────────────────┐
   │        Server SSL Certificate                │
   │   (certs/server/server.crt, 2048-bit RSA)    │
   │               Valid: 1 Year                  │
   │   SANs: localhost, 127.0.0.1,                │
   │         host.amitsharma.cloud                │
   └──────────────────────────────────────────────┘
```

### Folder Structure for Certificates

- `certs/ca/`: Stores the certificate authority private key (`ca.key`), root certificate (`ca.crt`), and signing serial file (`ca.srl`).
- `certs/server/`: Stores the server private key (`server.key`), Certificate Signing Request (`server.csr`), signed certificate (`server.crt`), and configuration extension file (`server_ext.cnf`).

### OpenSSL Prerequisite

To generate certificates, OpenSSL is required. The script automatically searches for:
1. Git for Windows OpenSSL (`C:\Program Files\Git\usr\bin\openssl.exe` or `C:\Program Files\Git\mingw64\bin\openssl.exe`)
2. OpenSSL installed directly in the system `PATH`.

The script displays the active version of OpenSSL and issues a warning if it is older than OpenSSL 1.1.1.

### Certificate Generation & Regeneration

To generate or regenerate the certificates:
1. Run the script:
   ```bash
   scripts\generate_certs.bat
   ```
2. If certificates already exist, you will be prompted:
   - **Overwrite (O)**: Re-generates all keys and certificates.
   - **Skip (S)**: Bypasses generation and proceeds straight to validation.
   - **Backup (B)**: Backs up current files to a timestamped folder (`certs_backup_YYYYMMDD_HHMMSS`) and generates new ones.

If Nginx is active, the script automatically reloads the running Nginx configuration using:
```bash
nginx.exe -p . -c proxy/nginx.conf -s reload
```

### Development Limitations

- **Browser Trust Warning**: Because the local Root CA is self-signed and not in the Windows Certificate Store, your browser will show a TLS warning. This is expected behavior for local development.
- **Single Host Restriction**: The server certificate is issued with SAN entries matching `localhost`, `127.0.0.1`, and `host.amitsharma.cloud`. If deploying to other local domain names, update the SAN configuration inside `certs/server/server_ext.cnf`.
- **mTLS Client Certificates**: Client certificate generation and Mutual TLS (mTLS) verification are out of scope for Part 6.2 and will be implemented in Part 6.3.
