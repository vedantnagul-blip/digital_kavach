# Digital Kavach FastAPI Bridge

Connects the Flutter app (`vedantnagul-blip/digital_kavach`) to the Python
detection engine (`vedantnagul-blip/digital-kavach`) over HTTP/JSON.

> **Python version:** `vedantnagul-blip/digital-kavach` requires **Python 3.11+**.
> Activate its virtual environment (`.venv`) before installing or running.

## 1. Start the Python FastAPI server

Replace `<PATH_TO_PYTHON_REPO>` with the actual folder containing
`vedantnagul-blip/digital-kavach` (for example `E:\digital-kavach`).

### Windows PowerShell (from `E:\digital_kavach`)

```powershell
# Optional: activate your Python repo's 3.11+ venv if it has one:
# E:\digital-kavach\.venv\Scripts\Activate.ps1

pip install -r .\python_api\requirements-api.txt
$env:KAVACH_PYTHON_ROOT = "E:\digital-kavach"
$env:KAVACH_API_KEY = "dev-secret"
uvicorn api:app --app-dir .\python_api --host 0.0.0.0 --port 8000
```

### macOS / Linux

```bash
pip install -r ./python_api/requirements-api.txt
KAVACH_PYTHON_ROOT=/path/to/digital-kavach \
KAVACH_API_KEY=dev-secret \
uvicorn api:app --app-dir ./python_api --host 0.0.0.0 --port 8000
```

### Alternative: copy into the Python repo root

Copy `api.py`, `requirements-api.txt`, and `Dockerfile` into the root of
`vedantnagul-blip/digital-kavach` and run:

- **PowerShell:**
  ```powershell
  pip install -r requirements.txt -r requirements-api.txt
  $env:KAVACH_API_KEY = "dev-secret"
  uvicorn api:app --host 0.0.0.0 --port 8000
  ```
- **macOS / Linux:**
  ```bash
  pip install -r requirements.txt -r requirements-api.txt
  KAVACH_API_KEY=dev-secret uvicorn api:app --host 0.0.0.0 --port 8000
  ```

## 2. Test the server

### Windows PowerShell

```powershell
Invoke-RestMethod http://localhost:8000/health

Invoke-RestMethod -Method Post http://localhost:8000/v1/scan `
  -Headers @{ "x-api-key" = "dev-secret" } `
  -ContentType "application/json" `
  -Body '{"type":"message","value":"Your KYC will expire. Click the link and share your OTP."}'
```

### macOS / Linux

```bash
curl http://localhost:8000/health

curl -X POST http://localhost:8000/v1/scan \
  -H "Content-Type: application/json" \
  -H "x-api-key: dev-secret" \
  -d '{"type":"message","value":"Your KYC will expire. Click the link and share your OTP."}'
```

## 3. Run the Flutter app pointing at it

- **Android emulator** (`localhost` on your PC is `10.0.2.2`):
  - **PowerShell:**
    ```powershell
    flutter run --dart-define=KAVACH_PY_API_URL=http://10.0.2.2:8000 --dart-define=KAVACH_PY_API_KEY=dev-secret
    ```
  - **macOS / Linux:**
    ```bash
    flutter run \
      --dart-define=KAVACH_PY_API_URL=http://10.0.2.2:8000 \
      --dart-define=KAVACH_PY_API_KEY=dev-secret
    ```
- **Physical Android phone** (same Wi-Fi, replace with your PC's LAN IP):
  ```powershell
  flutter run --dart-define=KAVACH_PY_API_URL=http://192.168.1.50:8000 --dart-define=KAVACH_PY_API_KEY=dev-secret
  ```

`android/app/src/debug/AndroidManifest.xml` allows cleartext HTTP in **debug**
builds only. Release builds require **HTTPS** (e.g. Cloud Run).

## 4. Deploy to Google Cloud Run (production)

After copying `api.py`, `requirements-api.txt`, and `Dockerfile` into
`vedantnagul-blip/digital-kavach`:

```bash
gcloud run deploy digital-kavach-api \
  --source . \
  --region asia-south1 \
  --set-env-vars KAVACH_API_KEY=your-strong-secret,KAVACH_LOG_PREDICTIONS=false
```

Then build Flutter with the HTTPS URL:

```bash
flutter build apk --release \
  --dart-define=KAVACH_PY_API_URL=https://digital-kavach-api-xxxxx-el.a.run.app \
  --dart-define=KAVACH_PY_API_KEY=your-strong-secret
```
