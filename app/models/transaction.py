
from sqlalchemy import Column,Integer,String
from app.core.database import Base

class Transaction(Base):
    __tablename__="transactions"
    id=Column(Integer,primary_key=True)
    txn_type=Column(String)
    amount=Column(String)
    stan=Column(String,unique=True)
    rrn=Column(String)
    auth_code=Column(String)
    invoice_no=Column(String)
    status=Column(String)
