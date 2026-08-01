
from fastapi import APIRouter
from pydantic import BaseModel
from app.services.transaction_service import create_sale

router=APIRouter()

class Req(BaseModel):
    amount:str=""
    stan:str=""

@router.post("/reversal")
def handler(req:Req):
    return {"respCode":"00","respMsg":"REVERSAL SUCCESS"}
