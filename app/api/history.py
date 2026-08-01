from fastapi import APIRouter
from app.core.database import SessionLocal
from app.models.transaction import Transaction

router=APIRouter()

@router.get("/transactions")
def transactions():
    db=SessionLocal()
    rows=db.query(Transaction).all()
    out=[{
        "id":r.id,
        "type":r.txn_type,
        "amount":r.amount,
        "stan":r.stan,
        "rrn":r.rrn,
        "status":r.status
    } for r in rows]
    db.close()
    return out

@router.get("/batch/summary")
def batch():
    db=SessionLocal()
    rows=db.query(Transaction).filter_by(status="APPROVED").all()
    total=sum(int(x.amount or 0) for x in rows)
    db.close()
    return {"approvedCount":len(rows),"approvedAmount":total}
