generate-data:
	python data/generate_synthetic.py

baseline:
	python python/baseline_logistic.py

test:
	python -m unittest discover -s tests -p "test_*_unittest.py"

all: generate-data baseline test
