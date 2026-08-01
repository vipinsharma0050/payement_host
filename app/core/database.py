
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

engine=create_engine("sqlite:///db/host.db",future=True)
SessionLocal=sessionmaker(bind=engine,autocommit=False,autoflush=False,future=True)
Base=declarative_base()
