"""Sanity checks for the synthetic cohort."""
import csv
from pathlib import Path

DATA = Path(__file__).parents[1] / "data" / "synthetic_admissions.csv"

def test_schema_and_ranges():
    assert DATA.exists(), "Generate the synthetic cohort first"
    with DATA.open(encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    required = {"admission_id", "age", "prior_visits", "length_of_stay", "comorbidity", "second_visit_30d"}
    assert required.issubset(rows[0])
    for row in rows:
        assert 18 <= int(row["age"]) <= 95
        assert int(row["prior_visits"]) >= 0
        assert 1 <= int(row["length_of_stay"]) <= 14
        assert 0 <= int(row["comorbidity"]) <= 5
        assert row["second_visit_30d"] in {"0", "1"}

def test_no_future_outcome_feature():
    with DATA.open(encoding="utf-8", newline="") as handle:
        columns = set(next(csv.reader(handle)))
    forbidden = {"readmission_date", "days_to_readmission", "future_visit_count"}
    assert not columns.intersection(forbidden)
