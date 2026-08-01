from fastapi import APIRouter
from pydantic import BaseModel
from app.services.validation_service import validate
from app.services.transaction_service import create_sale
import time

router=APIRouter()

class Req(BaseModel):
    mid:str
    tid:str
    amount:str
    stan:str

@router.post("/sale")
def sale(req:Req):
    start=time.time()
    ok,res=validate(req.mid,req.tid)
    if not ok:
        return res
    out=create_sale(req.amount,req.stan)
    out["traceId"]=res["traceId"]
    out["responseTimeMs"]=int((time.time()-start)*1000)
    return out
