# EP Copilot — Self-Healing RAG for ONNX Runtime Execution Provider Docs

## Review the project

**Review the source excerpts before the answer.** Serve the project locally as described below, then open the HTML interface. Inspect the supporting ONNX Runtime documentation beside any generated answer. Answer synthesis and source refresh have separate credentials.

[Copilot UI](ep-copilot.html) · [Run instructions](#running-it)

Built for **Into the Scrape-Verse** (WeMakeDevs × Bright Data hackathon).

## The problem

ONNX Runtime's execution-provider documentation (QNN, NNAPI, CoreML, TensorRT, etc.) is scattered across a dozen separate pages with no unified search. As someone deploying models on-device (ONNX Runtime on Android, Qualcomm Dragonwing/QNN, TFLite INT8), I've personally hit this — finding a specific config flag means manually digging through the right EP's page every time.

## What this does

1. **Scrapes** ONNX Runtime's execution-provider docs using **Bright Data Scraper Studio**, turning each page into clean structured JSON (headings, code examples, full content).
2. **Self-heals on a schedule** — a script runs `bdata scraper heal` against the collector, auto-approves the fix, and re-scrapes all four pages fresh. Scheduled nightly via Windows Task Scheduler, so the corpus stays current without manual intervention.
3. **Chunks + indexes** the scraped JSON client-side (no server, no database) into overlapping ~220-word windows.
4. **Answers questions** using a two-stage RAG pipeline: TF-IDF retrieval finds the most relevant passages, then a real Claude API call synthesizes a structured, cited answer — grounded only in the retrieved docs, never hallucinated.

## Pipeline

```
Task Scheduler (nightly)
        │
        ▼
bdata scraper heal  →  bdata scraper approve  →  bdata scraper run (×4 pages)
        │
        ▼
   fresh JSON  →  client-side chunking  →  TF-IDF retrieval  →  Claude synthesis  →  cited answer
```

## Collector

- **Collector ID:** `c_mt5dq7qu1u2gqgznd8`
- **Target pages:** QNN, NNAPI, CoreML, and TensorRT execution provider docs on onnxruntime.ai
- **Self-heal:** a genuine heal cycle was run manually against this collector first (heal → approve → re-run verified) — see `heal-log.txt` for that transcript. The same heal-and-refresh logic is now automated in `refresh-docs.ps1`.

## Files

| File | What it is |
|---|---|
| `ep-copilot.html` | The full app — open in any browser, drag in the JSON files below, ask questions |
| `refresh-docs.ps1` | Automation script: heals the collector, approves the fix, re-scrapes all 4 EP pages |
| `onnx_qnn.json`, `onnx_nnapi.json`, `onnx_coreml.json`, `onnx_tensorrt.json` | Sample scraped output from each EP docs page |
| `onnx_qnn_healed.json` | Re-scraped output after the first manual heal cycle |
| `heal-log.txt` | Terminal transcript of the original manual self-heal cycle |

## Running it

No install needed for the app itself — it's a single static HTML file.

1. Open `ep-copilot.html` in a browser
2. Drag the four `onnx_*.json` files onto the upload zone
3. Ask a question, e.g. *"how do I enable QNN HTP burst performance mode?"*

### Automated nightly refresh (optional)

`refresh-docs.ps1` heals the collector, approves the fix if one was made, and re-scrapes all four EP pages into a `data/` folder, logging everything to `refresh-log.txt`.

Run it manually once to verify:

```powershell
powershell -ExecutionPolicy Bypass -File .\refresh-docs.ps1
```

To run it automatically every night, schedule it with Windows Task Scheduler:
1. Task Scheduler → Create Basic Task
2. Trigger: Daily, e.g. 2:00 AM
3. Action: Start a program → `powershell.exe`
4. Arguments: `-ExecutionPolicy Bypass -File "C:\path\to\refresh-docs.ps1"`

**Known limitation:** this runs locally, so it only fires if the machine is on at the scheduled time. A cloud-scheduled version (GitHub Actions cron, running `bdata` against Bright Data's API on a schedule regardless of any local machine's state) is the natural next step for always-on freshness.

### Manual re-scrape or heal

```bash
npm install -g @brightdata/cli
bdata login
bdata scraper run c_mt5dq7qu1u2gqgznd8 <execution-provider-doc-url> --pretty > output.json
bdata scraper heal c_mt5dq7qu1u2gqgznd8 "<what to fix>"
bdata scraper approve c_mt5dq7qu1u2gqgznd8
```

## Why this approach

- **Real self-healing, not simulated** — the heal shown in the demo is an actual `bdata scraper heal` → `approve` → re-run cycle against the live collector, not a scripted UI animation.
- **Scheduled, not one-off** — the same heal logic is wired into an unattended nightly job, so the pipeline reacts to doc changes on its own rather than requiring a person to notice something broke.
- **Grounded answers** — retrieval happens before synthesis, and the synthesis prompt explicitly instructs the model to answer only from retrieved context and cite sources, reducing hallucination risk on technical config details.
- **No server, no API key required from the user** — the app itself runs entirely client-side in the browser.
