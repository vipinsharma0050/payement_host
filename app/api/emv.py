from fastapi import APIRouter
from app.services.emv_service import parse_tlv

router=APIRouter()

@router.post("/emv/parse")
def emv(body:dict):
    return {"parsed":parse_tlv(body.get("data",""))}
