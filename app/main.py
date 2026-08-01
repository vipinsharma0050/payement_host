from fastapi import FastAPI
import app.core.init_db
from app.core.version import APP_NAME,VERSION
from app.api.health import router as health_router
from app.api.login import router as login_router
from app.api.sale import router as sale_router
from app.api.void import router as void_router
from app.api.refund import router as refund_router
from app.api.reversal import router as reversal_router
from app.api.settlement import router as settlement_router
from app.api.version import router as version_router
from app.api.emv import router as emv_router
from app.api.history import router as history_router

app=FastAPI(title=f"{APP_NAME} {VERSION}")
for r in [health_router,login_router,sale_router,void_router,refund_router,reversal_router,settlement_router,version_router,emv_router,history_router]:
    app.include_router(r)
