"""Send rows of a CICIDS2017 CSV to the backend so the AI model checks them.

python send_flows.py <file.csv> <email> <password> [--rows 200]
"""
import argparse
import json
import urllib.request

import pandas as pd

API = "http://127.0.0.1:8000"


def post(path, body, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(API + path, json.dumps(body).encode(), headers)
    with urllib.request.urlopen(request) as response:
        return json.load(response)


parser = argparse.ArgumentParser()
parser.add_argument("csv")
parser.add_argument("email")
parser.add_argument("password")
parser.add_argument("--rows", type=int, default=200)
args = parser.parse_args()

frame = pd.read_csv(args.csv, low_memory=False, encoding="latin-1")
frame.columns = [c.strip() for c in frame.columns]
# Mix attack and normal rows so the demo shows both.
if "Label" in frame.columns:
    attacks = frame[frame["Label"] != "BENIGN"].head(args.rows // 10)
    frame = pd.concat([frame[frame["Label"] == "BENIGN"].head(args.rows - len(attacks)), attacks])
    frame = frame.drop(columns="Label")
else:
    frame = frame.head(args.rows)

token = post("/auth/login", {"email": args.email, "password": args.password})["access_token"]
flows = json.loads(frame.to_json(orient="records"))
result = post("/threats/analyze", {"flows": flows}, token)
print(f"Analyzed {result['analyzed']} flows, found {result['attacks']} attacks.")
