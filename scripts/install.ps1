# install.ps1 — Windows installer for the Open Claude Code Starter Pack
#
# Usage (PowerShell):
#   cd claude-bridge-starter
#   .\scripts\install.ps1
#   .\scripts\install.ps1 -Preset hybrid     # non-interactive preset choice
#
# Strongly recommended: use WSL2 instead. Run install.sh inside WSL2 — fewer edge cases.

param(
    [string]$Preset = "",
    [switch]$Local
)

$ErrorActionPreference = "Stop"

$PackDir = (Get-Item (Split-Path -Parent $PSCommandPath)).Parent.FullName
$HomeCcr = "$HOME\.claude-bridge"

Write-Host ""
Write-Host "Open Claude Code Starter Pack - installer (Windows)" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Strongly recommend using WSL2 instead - run scripts/install.sh in there." -ForegroundColor Yellow
Write-Host ""

# 1. Check Node
Write-Host "[1/5] Checking Node..."
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "  X Node is not installed. Install Node 18+ from https://nodejs.org and re-run." -ForegroundColor Red
    exit 1
}
$nodeVersion = (node -v) -replace 'v',''
$nodeMajor = [int]($nodeVersion -split '\.')[0]
if ($nodeMajor -lt 18) {
    Write-Host "  X Node $nodeMajor detected. Need 18+. Upgrade and re-run." -ForegroundColor Red
    exit 1
}
Write-Host "  OK Node $(node -v)"

# 2. Install router
Write-Host ""
Write-Host "[2/5] Installing @100x/open-claude-bridge (provides 'cbridge')..."
if (Get-Command cbridge -ErrorAction SilentlyContinue) {
    Write-Host "  OK cbridge already installed"
} else {
    if ($Local) {
        Write-Host "  -> installing from local source: $PackDir\router"
        npm install -g "$PackDir\router"
    } else {
        $hasRemote = $false
        try { npm view "@100x/open-claude-bridge" version 2>$null | Out-Null; $hasRemote = $LASTEXITCODE -eq 0 } catch {}
        if ($hasRemote) {
            npm install -g "@100x/open-claude-bridge"
        } else {
            Write-Host "  ! @100x/open-claude-bridge not on npm yet - installing from local source"
            npm install -g "$PackDir\router"
        }
    }
    Write-Host "  OK Installed"
}

# 3. Choose preset + drop config
Write-Host ""
Write-Host "[3/5] Configuring $HomeCcr ..."
if (-not (Test-Path $HomeCcr)) { New-Item -ItemType Directory -Path $HomeCcr | Out-Null }

if (-not $Preset) {
    Write-Host "  Choose a preset:"
    Write-Host "    1) openrouter   - OpenRouter only (default; Kimi K2 + Qwen + DeepSeek)"
    Write-Host "    2) hybrid       - Sonnet/Opus default, local Ollama for background"
    Write-Host "    3) local-first  - Ollama default, OpenRouter for long-context"
    Write-Host "    4) free         - OpenRouter free-tier models with Ollama fallback"
    $choice = Read-Host "  Enter 1-4 [1]"
    switch ($choice) {
        ""  { $Preset = "openrouter" }
        "1" { $Preset = "openrouter" }
        "2" { $Preset = "hybrid" }
        "3" { $Preset = "local-first" }
        "4" { $Preset = "free" }
        default { Write-Host "  ! Invalid choice; defaulting to openrouter"; $Preset = "openrouter" }
    }
}

$PresetFile = "$PackDir\router\presets\$Preset.json"
if (-not (Test-Path $PresetFile)) {
    Write-Host "  X Unknown preset: $Preset" -ForegroundColor Red
    exit 1
}

$configPath = "$HomeCcr\config.json"
if (Test-Path $configPath) {
    Write-Host "  ! Existing config found. Backing up to config.json.bak"
    Copy-Item $configPath "$configPath.bak"
}
Copy-Item $PresetFile $configPath
Write-Host "  OK Active preset: $Preset -> $configPath"

if (-not (Test-Path "$HomeCcr\extensions")) { New-Item -ItemType Directory -Path "$HomeCcr\extensions" | Out-Null }
if (-not (Test-Path "$HomeCcr\presets"))    { New-Item -ItemType Directory -Path "$HomeCcr\presets" | Out-Null }
Copy-Item "$PackDir\router\extensions\*.js"   "$HomeCcr\extensions\" -Force
Copy-Item "$PackDir\router\presets\*.json"    "$HomeCcr\presets\"    -Force
Write-Host "  OK Extensions and presets staged"

# 4. Check for OPENROUTER_API_KEY
Write-Host ""
Write-Host "[4/5] Checking OPENROUTER_API_KEY..."
if (-not $env:OPENROUTER_API_KEY) {
    Write-Host "  ! OPENROUTER_API_KEY not set." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Get a key from https://openrouter.ai"
    Write-Host "  Then set it for your user:"
    Write-Host ""
    Write-Host "      [Environment]::SetEnvironmentVariable('OPENROUTER_API_KEY', 'sk-or-...', 'User')"
    Write-Host ""
    Write-Host "  Then restart your PowerShell session."
} else {
    Write-Host "  OK OPENROUTER_API_KEY is set"
}

# 5. Optional: copy project template
Write-Host ""
Write-Host "[5/5] Project template..."
$copy = Read-Host "  Copy project-template into CURRENT directory ($PWD)? [y/N]"
if ($copy -eq 'y' -or $copy -eq 'Y') {
    if ((Test-Path ".\CLAUDE.md") -or (Test-Path ".\.claude")) {
        Write-Host "  ! CLAUDE.md or .claude\ already exists. Skipping."
    } else {
        Copy-Item "$PackDir\project-template\CLAUDE.md" ".\CLAUDE.md"
        Copy-Item "$PackDir\project-template\.claude" ".\.claude" -Recurse
        Write-Host "  OK Copied"
    }
}

Write-Host ""
Write-Host "Done." -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Set OPENROUTER_API_KEY if you haven't"
Write-Host "  2. Start router:   cbridge start"
Write-Host "  3. Open Claude:    cbridge code"
Write-Host "  4. Switch preset:  cbridge preset use <openrouter|hybrid|local-first|free>"
Write-Host "  5. Sanity check:   cbridge doctor"
Write-Host ""
