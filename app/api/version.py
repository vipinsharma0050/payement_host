import json
from pathlib import Path
from fastapi import APIRouter
from app.core.version import *

router=APIRouter()

@router.get("/version")
def version():
    mode = "HTTP"
    transport = "Direct"
    
    try:
        server_cfg_path = Path("config/server.json")
        if server_cfg_path.exists():
            cfg = json.loads(server_cfg_path.read_text())
            mode = cfg.get("mode", "HTTP")
            if cfg.get("cloudflare", False):
                transport = "Cloudflare"
            else:
                transport = "Direct"
    except Exception:
        pass

    return {
        "application":APP_NAME,
        "version":VERSION,
        "build":BUILD,
        "release":RELEASE,
        "mode":mode,
        "transport":transport
    }

