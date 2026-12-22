from fastapi import APIRouter

router = APIRouter(
    prefix="/phishing",
    tags=["Banking Phishing Detection"],
)


@router.get("/status")
def get_phishing_status():
    return {
        "module": "Banking Phishing Detection",
        "status": "initialized",
        "model_loaded": False,
        "message": "Phishing detection module initialized. ML model not yet trained or loaded.",
    }

