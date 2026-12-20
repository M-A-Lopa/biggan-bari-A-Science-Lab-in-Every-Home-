#!/usr/bin/env python3
"""Verify LocalDB's exact SQLite DDL and query contract using Python's sqlite3."""
import re
import sqlite3
from pathlib import Path

LOCAL_DB_GD = Path(__file__).resolve().parent.parent / "scripts" / "database" / "local_db.gd"


def extract_schema_statements(gd_text: str) -> list[str]:
    m = re.search(r"const SCHEMA_STATEMENTS := \[(.*?)\n\]", gd_text, re.S)
    assert m, "SCHEMA_STATEMENTS not found in local_db.gd"
    block = m.group(1)
    stmts = re.findall(r'"""(.*?)"""|"([^"\n]+)"', block, re.S)
    return [a.strip() or b.strip() for a, b in stmts if (a.strip() or b.strip())]


def main() -> None:
    stmts = extract_schema_statements(LOCAL_DB_GD.read_text(encoding="utf-8"))
    assert len(stmts) >= 9, f"Expected >= 9 DDL statements, got {len(stmts)}"

    conn = sqlite3.connect(":memory:")
    for sql in stmts:
        conn.execute(sql)

    # Seed chapter_progress
    for ch, num, unl in [("PHY_CH01", 1, 1), ("PHY_CH02", 2, 0), ("PHY_CH03", 3, 0), ("PHY_CH04", 4, 0)]:
        conn.execute(
            "INSERT OR IGNORE INTO chapter_progress (student_id, chapter_id, chapter_number, unlocked, updated_at) VALUES (?, ?, ?, ?, ?);",
            ("stu-1", ch, num, unl, "2026-12-16T00:00:00Z"),
        )

    # Upsert profile
    conn.execute(
        """
        INSERT INTO profile (
            id, user_id, full_name, login_email, guardian_contact, school_name,
            class_grade, role, consent_marked, access_token, refresh_token,
            token_expires_at, privacy_accepted, created_at, updated_at
        ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            full_name = excluded.full_name,
            consent_marked = excluded.consent_marked;
        """,
        ("stu-1", "নুসরাত", "g@example.com", "017", "স্কুল", 9, "student", 1, "", "", 0, 1, "t1", "t1"),
    )

    # Insert attempt, error, sync_queue
    conn.execute(
        """
        INSERT INTO attempts (
            attempt_uuid, student_id, source_type, activity_id, chapter_id,
            submitted_answer, normalized_value, submitted_unit, is_correct,
            score_awarded, error_category, misconception_id, hints_used, created_at, synced
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0);
        """,
        ("u-1", "stu-1", "mission", "PHY_CH01_CH001", "PHY_CH01", "99", "99", "m", 0, 0.0, "calculation_error", "", 1, "t1"),
    )
    conn.execute(
        """
        INSERT INTO errors (
            error_uuid, attempt_uuid, student_id, activity_id, chapter_id, concept_id,
            student_answer, accepted_answer, error_category, misconception_id,
            explanation_bn, reviewed, created_at, synced
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, 0);
        """,
        ("e-1", "u-1", "stu-1", "PHY_CH01_CH001", "PHY_CH01", "PHY_CH01_C001", "99", "150 m", "calculation_error", "", "ব্যাখ্যা", "t1"),
    )
    conn.execute(
        """
        INSERT INTO sync_queue (
            event_uuid, student_id, activity_id, event_type, payload_json,
            sync_status, retry_count, last_error, server_ack_at, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, 'pending', 0, '', '', ?, ?);
        """,
        ("s-1", "stu-1", "PHY_CH01_CH001", "attempt_recorded", "{}", "t1", "t1"),
    )
    conn.commit()

    tables = {r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table';").fetchall()}
    for expected in ("profile", "chapter_progress", "mission_progress", "attempts", "errors", "sync_queue"):
        assert expected in tables, f"Missing table {expected}"
    assert conn.execute("SELECT COUNT(*) FROM chapter_progress;").fetchone()[0] == 4
    assert conn.execute("SELECT full_name FROM profile WHERE id=1;").fetchone()[0] == "নুসরাত"
    assert conn.execute("SELECT COUNT(*) FROM errors;").fetchone()[0] == 1
    assert conn.execute("SELECT COUNT(*) FROM sync_queue WHERE sync_status='pending';").fetchone()[0] == 1
    conn.close()
    print(f"SQLite schema test PASSED ({len(stmts)} DDL statements verified).")


if __name__ == "__main__":
    main()
