# CyberGuard AI

| Folder | Part | Came from |
|---|---|---|
| `app/` | Flutter app | `untitled/` |
| `backend/` | FastAPI + PostgreSQL | `CyberGuard_AI_MERGE/backend/` |
| `ai/` | Random Forest model and notebook | `CyberGuard-AI/` |

## Run
Double-click `start.bat`. Then use **Register** in the app to make an account
(any real-looking email, for example you@example.com).

Keep the "CyberGuard backend" window open. API docs: http://127.0.0.1:8000/docs

## Feed the AI model
The model needs CICIDS2017 network-flow rows (78 columns). With the dataset CSV:

    cd ai
    ..\backend\venv\Scripts\python.exe send_flows.py <file.csv> <email> <password>

Detected attacks are saved and appear in the app immediately.

## After changing app code
    cd app
    flutter build apk --debug

## Setting up on another PC
Install PostgreSQL, create a database `cyberguard`, write `backend/.env`
(DB_USER, DB_PASSWORD, DB_HOST, DB_PORT, DB_NAME, SECRET_KEY), then in `backend/`:

    python -m venv venv
    venv\Scripts\pip install -r requirements.txt
    venv\Scripts\python -m alembic upgrade head

## Security features
| Feature | How it works |
|---|---|
| Canary trap | `/api/v1/auth/hidden-canary`; any hit: risk 100, all users alerted, IP blocked |
| Impossible travel | Haversine speed between logins above 900 km/h raises an alert |
| SHAP explanation | Each AI alert lists the top features that raised the risk |
| IP block | "Block IP" in alert details; unblock under Settings |

### Demo (backend must be running)
    cd ai
    ..\backend\venv\Scripts\python.exe demo_attacks.py canary
    ..\backend\venv\Scripts\python.exe demo_attacks.py travel <email> <password>

`DEMO_MODE=true` in `backend/.env` lets a request from this PC pretend to come
from another IP (X-Forwarded-For). Set it to false for any real deployment.

## Limits
- Impossible travel needs a public IP. Home or lab addresses (192.168.x, 10.x)
  have no location, so they are skipped.
- Blocking is done by this backend only, not by a firewall. There are no admin
  roles: any logged-in user can block or unblock.
- Attack Map shows demo data.
- URL phishing scan is keyword-only and has no screen in the app.
- Push notifications (Firebase key is missing) and social logins do not work.
- Traffic is not captured automatically; flows must be sent to `/threats/analyze`.

## GeoIP database
`backend/data/geoip.mmdb` is DB-IP City Lite (December 2026), licence CC BY 4.0.
IP Geolocation by [DB-IP](https://db-ip.com). It is about 120 MB and not for Git;
on another PC download it from https://db-ip.com/db/download/ip-to-city-lite
