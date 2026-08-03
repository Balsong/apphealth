#!/usr/bin/env python3
"""
Import exercises from exercises-dataset into PostgreSQL.
Update DATA path to point to exercises.json on your machine.
Requires: docker running with apphealth-postgres-1 container.
"""
import json, subprocess, sys

DATA = "/Volumes/ADATA SE880/datasets /exercises-dataset/data/exercises.json"

MET_MAP = {
    "cardio": 8.0, "back": 4.5, "chest": 4.0,
    "shoulders": 4.0, "upper arms": 3.5, "lower arms": 3.0,
    "upper legs": 5.0, "lower legs": 4.5, "waist": 4.5, "neck": 3.0,
}

with open(DATA) as f:
    exercises = json.load(f)

print(f"Loaded {len(exercises)} exercises")

values = []
for ex in exercises:
    name = ex["name"].replace("'", "''")
    met  = MET_MAP.get(ex.get("body_part", ""), 4.0)
    muscle_group = (ex.get("muscle_group") or ex.get("body_part") or "other").replace("'", "''")
    body_part    = (ex.get("body_part") or "").replace("'", "''")
    equipment    = (ex.get("equipment") or "").replace("'", "''")
    target       = (ex.get("target") or "").replace("'", "''")
    sec          = ex.get("secondary_muscles") or []
    sec_arr      = "ARRAY[" + ",".join(f"'{s.replace(chr(39), chr(39)+chr(39))}'" for s in sec) + "]" if sec else "ARRAY[]::TEXT[]"
    instr        = (ex.get("instructions", {}).get("en") or "").replace("'", "''")
    image        = (ex.get("image") or "").replace("'", "''")

    values.append(
        f"('{name}', {met}, '{{}}', '{muscle_group}', "
        f"'{body_part}', '{equipment}', '{target}', "
        f"{sec_arr}, '{instr}', '{image}')"
    )

chunk_size = 100
total = 0
for i in range(0, len(values), chunk_size):
    chunk = values[i:i+chunk_size]
    sql = f"""
INSERT INTO exercises (name, met, joint_rules, muscle_group, body_part, equipment, target, secondary_muscles, instructions_en, image_path)
VALUES {','.join(chunk)}
ON CONFLICT (name) DO UPDATE SET
  body_part        = EXCLUDED.body_part,
  equipment        = EXCLUDED.equipment,
  target           = EXCLUDED.target,
  secondary_muscles= EXCLUDED.secondary_muscles,
  instructions_en  = EXCLUDED.instructions_en,
  image_path       = EXCLUDED.image_path;
"""
    result = subprocess.run(
        ["docker", "exec", "-i", "apphealth-postgres-1",
         "psql", "-U", "apphealth", "-d", "apphealth"],
        input=sql, capture_output=True, text=True
    )
    if result.returncode != 0:
        print(f"ERROR at chunk {i//chunk_size}: {result.stderr[:300]}")
        sys.exit(1)
    total += len(chunk)
    print(f"  Imported {total}/{len(exercises)}...", end="\r")

print(f"\nDone! {total} exercises imported.")
