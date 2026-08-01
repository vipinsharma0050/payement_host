# Nginx Reverse Proxy (Proxy Layer)

This directory contains the Nginx reverse proxy configuration and logs for the Generic Payment Host Simulator.

## Files

- `nginx.conf`: The static Nginx configuration file. It listens on port `443` over HTTPS, terminates SSL/TLS, and proxies incoming requests to the FastAPI backend running on `127.0.0.1:8000`.
- `logs/`: Directory for Nginx access and error logs (`access.log`, `error.log`).

## Configuration Details

- **Protocol & Port**: SSL/TLS enabled, listening on port `443`.
- **HTTP/2 Support**: Multiplexing is enabled using `http2` in the server block.
- **Locations Ordered**: Specific API routes are defined first, with the general fallback (`/`) placed last:
  1. `/health`
  2. `/docs`
  3. `/openapi.json`
  4. `/api/`
  5. `/`
- **Gzip**: Compression is enabled for static assets and API payloads to optimize transport latency.
- **Headers Passed**:
  - `Host`
  - `X-Real-IP`
  - `X-Forwarded-For`
  - `X-Forwarded-Proto`
  - `Connection` (set to `keep-alive`)
  - `Keep-Alive` (set to `timeout=60`)
