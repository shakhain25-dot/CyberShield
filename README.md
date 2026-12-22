# CyberShield AI

An AI-powered cybersecurity project focused on identifying banking phishing attempts and fraudulent financial transactions.

> **Development status:** CyberShield is currently in its foundation stage. The FastAPI backend and module status routes are in place. Datasets, trained machine-learning models, and prediction endpoints are still under development.

## 1. Project Overview

CyberShield AI is being developed as a modular cybersecurity system with two primary detection areas:

- **Banking Phishing Detection** — intended to identify phishing attempts targeting banking users.
- **Banking Transaction Fraud Detection** — intended to identify potentially fraudulent financial transactions.

The project separates the API backend, machine-learning development work, datasets, and trained model files to keep the codebase organized as development progresses.

## 2. Problem Statement

Banking users may be exposed to phishing attempts and fraudulent transactions. These threats can lead to financial loss and compromised information. CyberShield aims to explore machine-learning-based approaches for detecting these risks and providing an API through which detection functionality can eventually be accessed.

## 3. Project Objectives

- Build a modular backend for cybersecurity detection services.
- Develop separate machine-learning pipelines for phishing and transaction-fraud detection.
- Prepare and evaluate suitable datasets and models.
- Expose detection functionality through API endpoints.
- Keep the system maintainable and extensible as features are added.

## 4. Core Modules

### Banking Phishing Detection

This module is intended to support the detection of banking-related phishing attempts. Its machine-learning pipeline and prediction functionality are under development.

### Banking Transaction Fraud Detection

This module is intended to support the detection of potentially fraudulent banking transactions. Its dataset, trained model, and prediction functionality are under development.

## 5. Technology Stack

| Area | Technology |
|---|---|
| Programming language | Python |
| API framework | FastAPI |
| ASGI server | Uvicorn |
| Data processing | Pandas, NumPy, SciPy |
| Machine learning | Scikit-learn, XGBoost |
| Model utilities | Joblib |
| Visualization | Matplotlib, Seaborn |
| Notebook environment | Jupyter / JupyterLab |

The backend dependencies are listed in `backend/requirements.txt`.

## 6. Project Structure

```text
CyberShield/
├── backend/
│   ├── main.py
│   ├── requirements.txt
│   └── modules/
│       ├── __init__.py
│       ├── phishing/
│       │   ├── __init__.py
│       │   └── routes.py
│       └── transaction/
│           ├── __init__.py
│           └── routes.py
├── datasets/
├── documentation/
├── ml/
│   ├── phishing/
│   └── transaction/
├── models/
│   ├── phishing/
│   └── transaction/
├── .gitignore
└── README.md
```

The `datasets/`, `documentation/`, `ml/`, and `models/` directories are currently prepared for future work. Some are empty at this stage, so Git may not display or track them until files are added.

## 7. Current Development Status

| Component | Status |
|---|---|
| Project directory structure | Set up |
| Git repository and GitHub remote | Set up |
| FastAPI application entry point | Implemented |
| Phishing module status route | Implemented |
| Transaction module status route | Implemented |
| Dataset preparation | Not started |
| ML training pipelines | Under development |
| Trained model files | Not available yet |
| Prediction endpoints | Not implemented yet |
| Automated tests | Not added yet |

The current module status responses indicate that models are not loaded. The existing routes report module status; they do not perform predictions.

## 8. Installation and Setup

### Prerequisites

- Python installed
- Git installed
- A terminal such as PowerShell

### Clone the repository

```bash
git clone https://github.com/shakhain25-dot/CyberShield.git
cd CyberShield
```

### Create and activate a virtual environment

From the project root:

**Windows PowerShell**

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
```

If PowerShell blocks script activation, you can use Command Prompt and run:

```bat
.venv\Scripts\activate.bat
```

### Install dependencies

```bash
python -m pip install --upgrade pip
pip install -r requirements.txt
```

## 9. Running the Backend

Make sure the virtual environment is activated and the terminal is inside the `backend/` directory.

```bash
uvicorn main:app --reload
```

The development server will normally be available at:

- API root: `http://127.0.0.1:8000/`
- Health check: `http://127.0.0.1:8000/health`
- Interactive API documentation: `http://127.0.0.1:8000/docs`
- Alternative API documentation: `http://127.0.0.1:8000/redoc`

## 10. Current API Endpoints

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/` | Returns a backend running message |
| GET | `/health` | Checks backend health |
| GET | `/api/phishing/status` | Returns the banking phishing module status |
| GET | `/api/transaction/status` | Returns the banking transaction fraud module status |

These are currently status and health endpoints. Prediction endpoints will be added when the machine-learning pipelines and models are ready.

## 11. Future Improvements

- Collect and prepare suitable phishing and transaction datasets.
- Perform exploratory data analysis and preprocessing.
- Train, evaluate, and compare machine-learning models.
- Save and load trained models for inference.
- Implement prediction endpoints for both detection modules.
- Add input validation, error handling, and automated tests.
- Expand technical documentation with model details and evaluation results.
- Add deployment configuration when the application is ready.

---

**Note:** This repository is under active development. Features and implementation details may change as the project progresses.
