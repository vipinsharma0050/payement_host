from app.core.database import Base, engine, SessionLocal

from app.models.user import User
from app.models.transaction import Transaction   # <-- ADD THIS

Base.metadata.create_all(engine)

db = SessionLocal()

if not db.query(User).filter_by(username="admin").first():
    db.add(User(username="admin", password="admin123"))
    db.commit()

db.close()