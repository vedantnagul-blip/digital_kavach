# Build from the root of `vedantnagul-blip/digital-kavach` after copying
# `api.py` and `requirements-api.txt` into it:
#   docker build -t digital-kavach-api .
#   docker run -p 8000:8000 -e KAVACH_API_KEY=change-me digital-kavach-api
FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    KAVACH_LOG_PREDICTIONS=false

COPY requirements.txt requirements-api.txt ./
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt -r requirements-api.txt

COPY . .

EXPOSE 8000

CMD ["sh", "-c", "uvicorn api:app --host 0.0.0.0 --port ${PORT:-8000}"]
