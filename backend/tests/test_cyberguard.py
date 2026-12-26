"""Automated end-to-end smoke test suite for CyberGuard AI (no extra packages).

Runs against the live backend at http://127.0.0.1:8000 using a temporary test
account and cleans up ONLY its own rows in tearDownClass, preserving real user data.

Usage:
    cd backend
    .\\venv\\Scripts\\python.exe -m unittest tests/test_cyberguard.py -v
"""
import asyncio
import json
import sqlite3
import unittest
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import websockets

API = "http://127.0.0.1:8000"
WS_URL = "ws://127.0.0.1:8000/ws"
DB_PATH = Path(__file__).resolve().parents[1] / "data" / "cyberguard.db"

TEST_EMAIL = "unittest_runner@example.com"
TEST_USER = "UnitTestRunner"
TEST_PASS = "UnitPass123!"
CANARY_IP = "203.0.113.240"
BRUTE_IP = "203.0.113.241"
PROBE_IP = "203.0.113.242"


def api_call(method: str, path: str, body=None, token: str | None = None, xff: str | None = None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    if xff:
        headers["X-Forwarded-For"] = xff
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            raw = resp.read().decode()
            try:
                return resp.status, json.loads(raw)
            except Exception:
                return resp.status, raw
    except urllib.error.HTTPError as err:
        raw = err.read().decode()
        try:
            return err.code, json.loads(raw)
        except Exception:
            return err.code, raw


class CyberGuardLiveTests(unittest.TestCase):
    token: str = ""
    snapshots: dict[str, int] = {}

    @classmethod
    def setUpClass(cls):
        conn = sqlite3.connect(DB_PATH)
        for tbl in ("users", "threat_logs", "login_events", "phishing_scans", "devices", "incidents"):
            cls.snapshots[tbl] = conn.execute(f"SELECT COALESCE(MAX(id), 0) FROM {tbl}").fetchone()[0]
        conn.close()

        st, _ = api_call(
            "POST",
            "/auth/register",
            {"username": TEST_USER, "email": TEST_EMAIL, "password": TEST_PASS},
        )
        assert st == 201, f"Expected 201 on test user register, got {st}"
        st, tok = api_call("POST", "/auth/login", {"email": TEST_EMAIL, "password": TEST_PASS})
        assert st == 200, f"Expected 200 on test user login, got {st}"
        cls.token = tok["access_token"]

    @classmethod
    def tearDownClass(cls):
        conn = sqlite3.connect(DB_PATH)
        for tbl in ("incidents", "devices", "phishing_scans", "threat_logs", "login_events", "users"):
            conn.execute(f"DELETE FROM {tbl} WHERE id > ?", (cls.snapshots[tbl],))
        conn.execute("DELETE FROM blocked_ips WHERE ip = ?", (CANARY_IP,))
        conn.commit()
        conn.close()

    def test_01_root_and_health(self):
        st1, d1 = api_call("GET", "/")
        st2, d2 = api_call("GET", "/health")
        self.assertEqual(st1, 200)
        self.assertEqual(st2, 200)
        self.assertEqual(d2["status"], "healthy")
        self.assertIn("CyberGuard", d1["message"])

    def test_02_auth_duplicate_and_wrong_password(self):
        st_dup, _ = api_call(
            "POST",
            "/auth/register",
            {"username": TEST_USER, "email": TEST_EMAIL, "password": TEST_PASS},
        )
        st_bad, _ = api_call("POST", "/auth/login", {"email": TEST_EMAIL, "password": "wrong"})
        st_me, me = api_call("GET", "/auth/me", token=self.token)
        self.assertEqual(st_dup, 409)
        self.assertEqual(st_bad, 401)
        self.assertEqual(st_me, 200)
        self.assertEqual(me["email"], TEST_EMAIL)

    def test_03_loopback_cannot_be_blocked(self):
        st, res = api_call("POST", "/blocked-ips/", {"ip": "127.0.0.1", "reason": "test"}, token=self.token)
        self.assertEqual(st, 422)
        self.assertIn("cannot be blocked", res["detail"])

    def test_04_canary_trap_and_websocket_push(self):
        async def run():
            async with websockets.connect(f"{WS_URL}?token={self.token}") as ws:
                hello = json.loads(await asyncio.wait_for(ws.recv(), timeout=5))
                self.assertEqual(hello["type"], "connection")
                st1, _ = api_call("GET", "/api/v1/auth/hidden-canary", xff=CANARY_IP)
                push = json.loads(await asyncio.wait_for(ws.recv(), timeout=5))
                st2, _ = api_call("GET", "/health", xff=CANARY_IP)
                return st1, push, st2

        st1, push, st2 = asyncio.run(run())
        self.assertEqual(st1, 404)
        self.assertEqual(push["threat_type"], "Canary Trap")
        self.assertEqual(st2, 403)

        st_unb, _ = api_call("DELETE", f"/blocked-ips/{CANARY_IP}", token=self.token)
        st_ok, _ = api_call("GET", "/health", xff=CANARY_IP)
        self.assertEqual(st_unb, 200)
        self.assertEqual(st_ok, 200)

    def test_05_impossible_travel_rajshahi_to_london(self):
        st1, _ = api_call("POST", "/auth/login", {"email": TEST_EMAIL, "password": TEST_PASS}, xff="192.0.2.1")
        st2, _ = api_call("POST", "/auth/login", {"email": TEST_EMAIL, "password": TEST_PASS}, xff="198.51.100.1")
        self.assertEqual(st1, 200)
        self.assertEqual(st2, 200)
        _, threats = api_call("GET", "/threats/", token=self.token)
        travel_alerts = [t for t in threats if t["threat_type"] == "Impossible Travel"]
        self.assertGreaterEqual(len(travel_alerts), 1)
        self.assertIn("Rajshahi", travel_alerts[0]["description"])
        self.assertIn("London", travel_alerts[0]["description"])

    def test_06_ai_model_benign_missing_and_attack_shap(self):
        st_sf, sf = api_call("GET", "/demo/sample-flows")
        self.assertEqual(st_sf, 200)
        self.assertEqual(sf["feature_count"], 78)

        st_b, res_b = api_call("POST", "/threats/analyze", {"flows": [sf["benign_flow"]]}, token=self.token)
        self.assertEqual(st_b, 200)
        self.assertEqual(res_b["attacks"], 0)

        st_m, _ = api_call("POST", "/threats/analyze", {"flows": [{"Destination Port": 80}]}, token=self.token)
        self.assertEqual(st_m, 422)

        st_a, res_a = api_call(
            "POST",
            "/threats/analyze",
            {"flows": [sf["attack_probe_flow"]], "source_ip": PROBE_IP},
            token=self.token,
        )
        self.assertEqual(st_a, 200)
        self.assertEqual(res_a["attacks"], 1)
        _, saved = api_call("GET", f"/threats/{res_a['threat_ids'][0]}", token=self.token)
        self.assertIn("raised the risk by", saved["description"])

    def test_07_phishing_lexical_analyzer(self):
        st1, safe = api_call("POST", "/phishing/scan", {"url": "https://vu.edu.bd"}, token=self.token)
        st2, ip_url = api_call(
            "POST", "/phishing/scan", {"url": "http://198.51.100.20/secure-login-verify"}, token=self.token
        )
        st3, at_url = api_call(
            "POST", "/phishing/scan", {"url": "http://vu.edu.bd@evil-portal.tk/account/update"}, token=self.token
        )
        st4, kw_url = api_call(
            "POST", "/phishing/scan", {"url": "http://phishing-test.example.com"}, token=self.token
        )
        self.assertEqual((st1, st2, st3, st4), (201, 201, 201, 201))
        self.assertEqual(safe["scan_result"], "Safe")
        self.assertEqual(ip_url["scan_result"], "Suspicious")
        self.assertEqual(at_url["scan_result"], "Suspicious")
        self.assertEqual(kw_url["scan_result"], "Suspicious")

    def test_08_devices_and_incidents_crud(self):
        st_d, dev = api_call(
            "POST",
            "/devices/",
            {"device_name": "Smoke Phone", "device_type": "mobile", "operating_system": "Android"},
            token=self.token,
        )
        st_i, inc = api_call(
            "POST",
            "/incidents/",
            {"title": "Smoke Incident", "description": "Automated test", "priority": "high"},
            token=self.token,
        )
        self.assertEqual(st_d, 201)
        self.assertEqual(st_i, 201)
        self.assertEqual(api_call("DELETE", f"/incidents/{inc['id']}", token=self.token)[0], 200)
        self.assertEqual(api_call("DELETE", f"/devices/{dev['id']}", token=self.token)[0], 200)

    def test_09_portal_guards(self):
        self.assertEqual(api_call("GET", "/portal")[0], 200)
        self.assertEqual(api_call("GET", "/portal/api/search?q=security", xff="192.0.2.1")[0], 200)
        self.assertEqual(
            api_call("GET", "/portal/api/search?q=" + urllib.parse.quote("' OR 1=1 --"), xff=PROBE_IP)[0], 400
        )
        self.assertEqual(
            api_call("GET", "/portal/api/search?q=" + urllib.parse.quote("<script>alert(1)</script>"), xff=PROBE_IP)[0],
            400,
        )
        self.assertEqual(
            api_call("GET", "/portal/api/search?q=" + urllib.parse.quote("../../etc/passwd"), xff=PROBE_IP)[0], 400
        )
        for i in range(5):
            st_bf, _ = api_call(
                "POST", "/portal/api/login", {"email": TEST_EMAIL, "password": f"wrong{i}"}, xff=BRUTE_IP
            )
            self.assertEqual(st_bf, 401)
        _, threats = api_call("GET", "/threats/", token=self.token)
        types = {t["threat_type"] for t in threats}
        self.assertIn("SQL Injection Probe", types)
        self.assertIn("XSS Probe", types)
        self.assertIn("Path Traversal Probe", types)
        self.assertIn("Brute Force Attempt", types)

    def test_10_demo_dashboard_serves(self):
        st, html = api_call("GET", "/demo")
        self.assertEqual(st, 200)
        self.assertIn("CyberGuard", html)


if __name__ == "__main__":
    unittest.main()

