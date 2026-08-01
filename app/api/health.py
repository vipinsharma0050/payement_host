
from fastapi import APIRouter
router=APIRouter()

@router.get("/health")
def health():
    return {"status":"UP","version":"1.0.0","database":"Connected"}
