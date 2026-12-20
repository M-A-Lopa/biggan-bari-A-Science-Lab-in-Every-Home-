# Bondhu AI

Reads what a student types (Bangla or Banglish) and returns ids of authored dataset entries. It never writes text and stores nothing. The app shows the matching Bangla from `app/data`.

| File | What it does |
|---|---|
| `start_service.ps1` | starts the service on this PC |
| `service/app.py` | `POST /v1/detect`, `GET /v1/health` |
| `engine.py` | the search index and the decisions |
| `train.py` | fine-tunes `multilingual-e5-small`, saves to `model/` |
| `evaluate.py` | compares systems, writes `eval/results.md` and `model/calibration.json` |
| `evaluate_answers.py "<system>"` | the same for written ফলাফল যাচাই answers; "e5-small fine-tuned" also writes `model/answer_calibration.json` |
| `training/banglish_variants.json` | natural-spelling Banglish for the misconception sentences |
| `training/right_statements.json` | right statements, so they are not mistaken for misconceptions |

## Set up (once)

    python -m venv .venv
    .venv\Scripts\python -m pip install torch --index-url https://download.pytorch.org/whl/cu128
    .venv\Scripts\python -m pip install -r requirements.txt

On this PC, Windows Smart App Control blocks a file in the optional `kernels` package. Remove it with `.venv\Scripts\python -m pip uninstall kernels`; nothing here needs it.

## After the dataset changes

    .venv\Scripts\python evaluate.py     (about 15 minutes)
    .venv\Scripts\python train.py        (under a minute)
    .venv\Scripts\python evaluate_answers.py "e5-small fine-tuned"     (after train.py, about 10 seconds)

Then restart the service. It builds its index from `dataset/physics/*.json` when it starts.

## Using it from a phone

1. Phone and PC on the same Wi-Fi. Start with `.\start_service.ps1 -Lan` and allow it through Windows Firewall on private networks.
2. In `app/project.godot`, set `ai_service_url` under `[biggan_bari]` to `http://<PC address>:8000`, then export the app with the Internet permission on.

With `-Lan`, anyone on that Wi-Fi can call the service, so use it only on a network you trust.
