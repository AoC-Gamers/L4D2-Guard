"""Exercise the satellite's DDL and audit INSERT against SQLite."""
import re
import sqlite3
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "addons/sourcemod/scripting/l4d2_guard_sql.sp").read_text()


def query(start, end):
    fragment = SOURCE[SOURCE.index(start):SOURCE.index(end, SOURCE.index(start))]
    return "".join(re.findall(r'"([^"\n]*)"', fragment))


class SqlTickTests(unittest.TestCase):
    def test_fresh_and_existing_tables_preserve_nullable_ticks(self):
        create = query('"CREATE TABLE', ', generation);')
        insert = query('"INSERT INTO', ',\n\t\tname,')
        params = ("player", "STEAM_1:1:1", "127.0.0.1", "aimbot", 1, 2,
                  1, 2, 3, 0, 0, 0, "map", 2, "weapon", *([0] * 10), "1.8.4")
        migrations = re.findall(r'"(ALTER TABLE guard_detections [^"]*)"', SOURCE)
        self.assertEqual(len(migrations), 6)
        for legacy in (False, True):
            with self.subTest(legacy=legacy), sqlite3.connect(":memory:") as db:
                if legacy:
                    db.execute(create.split(", server_tick INTEGER")[0] + ")")
                    count = len(params)
                    db.execute("INSERT INTO guard_detections VALUES (" + ",".join(["?"] * count) + ")", params)
                db.execute(create)
                for ddl in migrations:
                    columns = {col[0] for col in db.execute("SELECT * FROM guard_detections WHERE 1=0").description}
                    if ddl.split()[-2] not in columns:
                        db.execute(ddl)
                for demo_tick in (-1, 0, 29484):
                    db.execute(insert % (*params, 29721, demo_tick, 0, "", "", ""))
                rows = db.execute("SELECT server_tick, demo_tick FROM guard_detections ORDER BY rowid").fetchall()
                expected = [(29721, None), (29721, 0), (29721, 29484)]
                self.assertEqual(rows, ([(None, None)] if legacy else []) + expected)
                self.assertEqual(db.execute("SELECT COUNT(*) FROM guard_detections WHERE hit_count IS NOT NULL OR hitgroups IS NOT NULL").fetchone(), (0,))
                distribution = '{"head":2,"chest":5,"left_arm":1}'
                db.execute(insert % (*params, 29721, 29484, 8, distribution, "hunter", ""))
                self.assertEqual(db.execute("SELECT detection, hit_count, hitgroups FROM guard_detections WHERE hit_count IS NOT NULL").fetchall(),
                                 [(2, 8, distribution)])
                lock = (*params[:3], "aimlock", *params[4:])
                db.execute(insert % (*lock, 29722, -1, 0, "", "tank", "smoker"))
                db.execute(insert % (*lock, 29723, -1, 0, "", "", "jockey"))
                classes = db.execute("SELECT infected_class, first_infected_class FROM guard_detections ORDER BY rowid").fetchall()
                self.assertEqual(classes, [(None, None)] * (3 + int(legacy)) +
                                 [("hunter", None), ("tank", "smoker"), (None, "jockey")])
