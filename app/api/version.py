from fastapi import APIRouter
from app.core.version import *

router=APIRouter()

@router.get("/version")
def version():
    return {
        "application":APP_NAME,
        "version":VERSION,
        "build":BUILD,
        "release":RELEASE
    }
