import json,time,uuid
from pathlib import Path

CFG=Path("config/config.json")

def validate(mid,tid):
    cfg=json.loads(CFG.read_text())

    if cfg.get("timeout",False):
        time.sleep(120)

    delay=cfg.get("delay",0)
    if delay:
        time.sleep(delay)

    if mid!=cfg["merchantId"]:
        return False,{
            "respCode":"03",
            "respMsg":"INVALID MERCHANT",
            "traceId":uuid.uuid4().hex[:16]
        }

    if tid!=cfg["terminalId"]:
        return False,{
            "respCode":"58",
            "respMsg":"INVALID TERMINAL",
            "traceId":uuid.uuid4().hex[:16]
        }

    return True,{
        "traceId":uuid.uuid4().hex[:16]
    }
