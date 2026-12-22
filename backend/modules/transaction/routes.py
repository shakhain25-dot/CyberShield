from fastapi import APIRouter

router = APIRouter(
    prefix="/transaction",
    tags=["Banking Transaction Fraud Detection"],
)


@router.get("/status")
def get_transaction_status():
    return {
        "module": "Banking Transaction Fraud Detection",
        "status": "initialized",
        "model_loaded": False,
        "message": "Transaction fraud detection module initialized. ML model not yet trained or loaded.",
    }

