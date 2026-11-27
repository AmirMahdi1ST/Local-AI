$ErrorActionPreference = "Stop"

$BinDir = $PSScriptRoot
Write-Host "[Local-AI] Fetching latest llama.cpp Windows x64 release from GitHub..." -ForegroundColor Cyan

$ApiUrl = "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=1"
$Release = (Invoke-RestMethod -Uri $ApiUrl -TimeoutSec 20)[0]
$Asset = $Release.assets | Where-Object { $_.name -match "bin-win-cpu-x64\.zip$" } | Select-Object -First 1

if (-not $Asset) {
    throw "Could not find win-cpu-x64.zip asset in release $($Release.tag_name)."
}

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("local-ai-install-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
$ZipPath = Join-Path $TmpDir $Asset.name

try {
    Write-Host "[Local-AI] Downloading $($Asset.name) ($([Math]::Round($Asset.size / 1MB, 1)) MB)..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $ZipPath
    Write-Host "[Local-AI] Extracting binaries into $BinDir ..." -ForegroundColor Cyan
    Expand-Archive -Path $ZipPath -DestinationPath $TmpDir -Force

    $ServerExe = Get-ChildItem -Path $TmpDir -Recurse -Filter "llama-server.exe" | Select-Object -First 1
    if (-not $ServerExe) {
        throw "llama-server.exe not found inside extracted archive."
    }

    Get-ChildItem -Path $ServerExe.DirectoryName -File | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $BinDir $_.Name) -Force
    }

    Write-Host "[Local-AI] Engine installed successfully! Local-AI is now 100% offline-ready." -ForegroundColor Green
} finally {
    Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
