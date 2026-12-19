#!/usr/bin/env python3
"""Live Supabase Stage 2 Auth & RLS verification (uses publishable key only)."""
import json
import urllib.error
import urllib.request

SUPABASE_URL = "https://phsipwlhuvueybryqxnv.supabase.co"
PUBLISHABLE_KEY = "sb_publishable_QNXpO49aqwCgQOm0Rv6D1Q_Ym0hmqxl"


def request(method: str, path: str, body: dict | None = None, token: str = "") -> tuple[int, object]:
    headers = {
        "apikey": PUBLISHABLE_KEY,
        "Content-Type": "application/json",
        "Accept": "application/json",
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(SUPABASE_URL + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            txt = resp.read().decode("utf-8")
            return resp.status, (json.loads(txt) if txt else {})
    except urllib.error.HTTPError as e:
        txt = e.read().decode("utf-8")
        try:
            return e.code, json.loads(txt)
        except Exception:
            return e.code, txt


def main() -> None:
    # 1. Unauthenticated SELECT on private tables must return 401 or [] (never leak rows)
    for table in ("profiles", "chapter_progress", "activity_attempts", "error_logs", "teacher_students"):
        code, data = request("GET", f"/rest/v1/{table}?select=*")
        assert code in (401, 403) or data == [], f"RLS leak on {table}: code={code}, data={data}"
        print(f"PASS: anon blocked from SELECT {table} (code={code})")

    # 2. Unauthenticated INSERT on Stage 8 sync tables must be rejected (401/403/400/404)
    fake_uuid = "00000000-0000-4000-8000-000000000000"
    insert_fixtures = {
        "activity_attempts": {
            "attempt_uuid": fake_uuid,
            "student_id": fake_uuid,
            "source_type": "mission",
            "activity_id": "PHY_CH01_CH001",
            "chapter_id": "PHY_CH01",
        },
        "error_logs": {
            "error_uuid": fake_uuid,
            "student_id": fake_uuid,
            "activity_id": "PHY_CH01_CH001",
            "chapter_id": "PHY_CH01",
        },
        "assessment_attempts": {
            "attempt_uuid": fake_uuid,
            "student_id": fake_uuid,
            "chapter_id": "PHY_CH01",
        },
        "sync_events": {
            "event_uuid": fake_uuid,
            "student_id": fake_uuid,
            "event_type": "test_anon_insert",
        },
    }
    for table, body in insert_fixtures.items():
        code, _ = request("POST", f"/rest/v1/{table}", body)
        assert code in (400, 401, 403, 404), f"RLS leak on INSERT {table}: code={code}"
        print(f"PASS: anon blocked from INSERT {table} (code={code})")

    # 3. SECURITY DEFINER trigger functions must NOT be callable via RPC
    code, _ = request("POST", "/rest/v1/rpc/handle_new_user", {})
    assert code in (401, 403, 404), f"handle_new_user RPC should be blocked, got {code}"
    print(f"PASS: handle_new_user RPC blocked (code={code})")

    # 4. Invalid login returns 400
    code, _ = request("POST", "/auth/v1/token?grant_type=password", {"email": "nobody@example.com", "password": "wrong"})
    assert code == 400, f"Expected 400 for invalid login, got {code}"
    print("PASS: invalid credentials rejected (400)")

    print("ALL SUPABASE AUTH & STAGE 8 SYNC RLS SMOKE TESTS PASSED!")


if __name__ == "__main__":
    main()
