import csv
import unittest
from pathlib import Path

DATA = Path(__file__).parents[1] / "data" / "synthetic_admissions.csv"

class SyntheticDataTests(unittest.TestCase):
    def setUp(self):
        self.assertTrue(DATA.exists(), "Generate the synthetic cohort first")
        with DATA.open(encoding="utf-8", newline="") as handle:
            self.rows = list(csv.DictReader(handle))

    def test_schema_and_ranges(self):
        required = {"admission_id", "age", "prior_visits", "length_of_stay", "comorbidity", "second_visit_30d"}
        self.assertTrue(required.issubset(self.rows[0]))
        for row in self.rows:
            self.assertTrue(18 <= int(row["age"]) <= 95)
            self.assertGreaterEqual(int(row["prior_visits"]), 0)
            self.assertTrue(1 <= int(row["length_of_stay"]) <= 14)
            self.assertTrue(0 <= int(row["comorbidity"]) <= 5)
            self.assertIn(row["second_visit_30d"], {"0", "1"})

    def test_no_future_outcome_feature(self):
        columns = set(self.rows[0])
        forbidden = {"readmission_date", "days_to_readmission", "future_visit_count"}
        self.assertFalse(columns.intersection(forbidden))

if __name__ == "__main__":
    unittest.main()
