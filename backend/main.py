from fastapi import FastAPI

from modules.phishing.routes import router as phishing_router
from modules.transaction.routes import router as transaction_router

app = FastAPI(
    title="CyberShield AI",
    description="Banking Phishing and Transaction Fraud Detection System",
    version="1.0.0"
)

app.include_router(phishing_router, prefix="/api")
app.include_router(transaction_router, prefix="/api")


@app.get("/")
def home():
    return {
        "message": "Welcome to CyberShield AI",
        "status": "Backend is running"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "project": "CyberShield AI"
    }