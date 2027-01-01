"""Generate a small synthetic cohort for reproducible demonstrations."""
from __future__ import annotations
import csv
import random
from pathlib import Path

SEED = 2026
N = 1000
OUT = Path(__file__).with_name("synthetic_admissions.csv")

def generate() -> None:
    rng = random.Random(SEED)
    rows = []
    for admission_id in range(1, N + 1):
        age = rng.randint(18, 95)
        prior_visits = rng.choices([0, 1, 2, 3, 4], weights=[45, 28, 15, 8, 4])[0]
        length_of_stay = rng.randint(1, 14)
        comorbidity = rng.randint(0, 5)
        probability = min(0.85, 0.08 + 0.035 * prior_visits + 0.025 * comorbidity + (0.03 if age >= 75 else 0.0))
        second_visit_30d = int(rng.random() < probability)
        rows.append({"admission_id": admission_id, "age": age, "prior_visits": prior_visits, "length_of_stay": length_of_stay, "comorbidity": comorbidity, "second_visit_30d": second_visit_30d})
    with OUT.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)

if __name__ == "__main__":
    generate()
    print(f"Generated {N} synthetic admissions at {OUT}")
