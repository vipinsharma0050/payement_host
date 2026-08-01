
import random,time
from app.core.database import SessionLocal
from app.models.transaction import Transaction

def create_sale(amount,stan):
    db=SessionLocal()
    if db.query(Transaction).filter_by(stan=stan).first():
        db.close()
        return {"respCode":"94","respMsg":"Duplicate STAN"}

    rrn=str(random.randint(100000000000,999999999999))
    auth=str(random.randint(100000,999999))
    inv=str(int(time.time()))

    txn=Transaction(
        txn_type="SALE",
        amount=amount,
        stan=stan,
        rrn=rrn,
        auth_code=auth,
        invoice_no=inv,
        status="APPROVED"
    )
    db.add(txn)
    db.commit()
    db.close()

    return {
        "respCode":"00",
        "respMsg":"APPROVED",
        "rrn":rrn,
        "authCode":auth,
        "invoiceNo":inv
    }
