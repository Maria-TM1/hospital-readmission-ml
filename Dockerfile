FROM python:3.11-slim

WORKDIR /app
COPY python/requirements.txt /app/python/requirements.txt
RUN pip install --no-cache-dir -r /app/python/requirements.txt
COPY data /app/data
COPY python /app/python
CMD ["sh", "-c", "python data/generate_synthetic.py && python python/baseline_logistic.py"]
