"""Show the security features from this PC (backend needs DEMO_MODE=true).

python demo_attacks.py canary
python demo_attacks.py travel <email> <password>
"""
import json
import sys
import urllib.error
import urllib.request

API = "http://127.0.0.1:8000"


def call(path, from_ip, body=None):
    headers = {"Content-Type": "application/json", "X-Forwarded-For": from_ip}
    data = json.dumps(body).encode() if body else None
    try:
        with urllib.request.urlopen(urllib.request.Request(API + path, data, headers)) as r:
            return r.status
    except urllib.error.HTTPError as error:
        return error.code


if sys.argv[1:2] == ["canary"]:
    attacker = "198.51.100.77"
    print("Attacker touches the trap ->", call("/api/v1/auth/hidden-canary", attacker))
    print("Attacker tries again     ->", call("/health", attacker), "(403 = blocked)")
elif sys.argv[1:2] == ["travel"] and len(sys.argv) == 4:
    body = {"email": sys.argv[2], "password": sys.argv[3]}
    print("Login from Rajshahi ->", call("/auth/login", "192.0.2.1", body))
    print("Login from London   ->", call("/auth/login", "198.51.100.1", body))
else:
    print(__doc__)
