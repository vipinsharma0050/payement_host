
from fastapi import APIRouter
from pydantic import BaseModel
from app.core.database import SessionLocal
from app.models.user import User
import secrets

router=APIRouter()

class LoginReq(BaseModel):
    username:str
    password:str

@router.post("/login")
def login(req:LoginReq):
    db=SessionLocal()
    u=db.query(User).filter_by(username=req.username,password=req.password).first()
    db.close()
    if not u:
        return {"respCode":"01","message":"Invalid Credentials"}
    return {"respCode":"00","message":"Login Success","token":secrets.token_hex(16)}
