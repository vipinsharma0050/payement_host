# Changelog

## v1.1.0 - Transaction Engine & TLS Infrastructure
- **Part 6.1A**: TLS Infrastructure integration.
- **Reverse Proxy**: Integrated Nginx as a reverse proxy for TLS termination.
- **Nginx Integration**: Added static `proxy/nginx.conf` and startup scripts.
- **TLS Configuration**: Added `config/tls.json` and `config/server.json`.
- **Scripts**: Added `scripts/run_tls.bat`, `scripts/start_nginx.bat`, and `scripts/generate_certs.bat` for process control.
- **Folder Structure**: Structured `certs/` and `proxy/` for certificate and reverse proxy organization.
- **Part 6.2**: Certificate Generation & TLS Certificate Management.
- **Local Root CA**: Implemented generation of a 10-year (3650 days) 4096-bit Root CA.
- **Server Certificate**: Implemented generation of a 365-day server key, CSR, and signed certificate with Subject Alternative Names (SANs) for localhost, 127.0.0.1, and host.amitsharma.cloud.
- **OpenSSL Version Check**: Added automatic detection and warning verification for OpenSSL (>= 1.1.1).
- **CA Serial File**: Enabled conditional CA serial file (`ca.srl`) generation and tracking.
- **Nginx Reload**: Added hot configuration reloading for Nginx on certificate modification.
