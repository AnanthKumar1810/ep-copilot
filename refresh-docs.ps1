# refresh-docs.ps1
# Nightly self-healing refresh for the EP Copilot doc corpus.
# Heals the collector against each execution-provider page, then re-scrapes,
# so the RAG tool always reflects the latest docs without manual intervention.

$collectorId = "c_mt5dq7qu1u2gqgznd8"
$outputDir = "$PSScriptRoot\data"
$logFile = "$PSScriptRoot\refresh-log.txt"

if (-Not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir | Out-Null
}

$pages = @{
    "qnn"      = "https://onnxruntime.ai/docs/execution-providers/QNN-ExecutionProvider.html"
    "nnapi"    = "https://onnxruntime.ai/docs/execution-providers/NNAPI-ExecutionProvider.html"
    "coreml"   = "https://onnxruntime.ai/docs/execution-providers/CoreML-ExecutionProvider.html"
    "tensorrt" = "https://onnxruntime.ai/docs/execution-providers/TensorRT-ExecutionProvider.html"
}

$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
Add-Content -Path $logFile -Value "`n===== Refresh run: $timestamp ====="

# Step 1: ask the collector to heal itself against any structural drift.
Add-Content -Path $logFile -Value "Running self-heal..."
$healOutput = bdata scraper heal $collectorId "check for any changes in page structure across execution provider docs and repair extraction if needed" 2>&1
Add-Content -Path $logFile -Value $healOutput

# Only approve if the heal actually produced a change to review.
if ($healOutput -match "awaiting approval") {
    Add-Content -Path $logFile -Value "Approving healed version..."
    $approveOutput = bdata scraper approve $collectorId 2>&1
    Add-Content -Path $logFile -Value $approveOutput
}

# Step 2: re-scrape every page fresh, overwriting the data the app reads from.
foreach ($name in $pages.Keys) {
    $url = $pages[$name]
    $outFile = "$outputDir\onnx_$name.json"
    Add-Content -Path $logFile -Value "Refreshing $name from $url ..."
    bdata scraper run $collectorId $url --pretty | Out-File -FilePath $outFile -Encoding utf8
    Add-Content -Path $logFile -Value "Saved to $outFile"
}

Add-Content -Path $logFile -Value "Refresh complete: $timestamp`n"
