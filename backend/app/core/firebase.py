
import firebase_admin
from firebase_admin import credentials
from pathlib import Path


# Locate the Firebase service account key
BASE_DIR = Path(__file__).resolve().parents[2]

FIREBASE_CREDENTIALS = (
    BASE_DIR / "secrets" / "firebase-service-account.json"
)


# Initialize Firebase only once
if not firebase_admin._apps:
    cred = credentials.Certificate(str(FIREBASE_CREDENTIALS))
    firebase_admin.initialize_app(cred)


print("Firebase Admin SDK initialized successfully!")
