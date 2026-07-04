#!/usr/bin/env bash
# install.sh — one-shot installer for the Claude Code Starter Pack
# Mac / Linux / WSL2
#
# Usage:
#   cd claude-bridge-starter
#   bash scripts/install.sh
#   bash scripts/install.sh --preset hybrid     # non-interactive preset choice
#
# What this does:
#   1. Checks Node version
#   2. Installs the @100x/open-claude-bridge package globally (provides `cbridge`)
#   3. Drops chosen preset + our extensions into ~/.claude-bridge/
#   4. Reminds you to set OPENROUTER_API_KEY
#   5. Copies project-template into the current working directory (optional)
#
# Idempotent — safe to run multiple times.

set -euo pipefail

PACK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHELL_RC="$HOME/.zshrc"
[ -f "$HOME/.bashrc" ] && [ ! -f "$HOME/.zshrc" ] && SHELL_RC="$HOME/.bashrc"
HOME_CCR="$HOME/.claude-bridge"

PRESET=""
USE_LOCAL_PACKAGE="${USE_LOCAL_PACKAGE:-0}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --preset) PRESET="$2"; shift 2 ;;
    --local)  USE_LOCAL_PACKAGE=1; shift ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

echo ""
echo "Open Claude Code Starter Pack — installer"
echo "========================================="
echo ""

# 1. Check Node
echo "[1/5] Checking Node..."
if ! command -v node &> /dev/null; then
  echo "  ✗ Node is not installed. Install Node 18+ from https://nodejs.org and re-run."
  exit 1
fi
NODE_MAJOR=$(node -v | sed 's/v//' | cut -d. -f1)
if [ "$NODE_MAJOR" -lt 18 ]; then
  echo "  ✗ Node $NODE_MAJOR detected. Need 18+. Upgrade and re-run."
  exit 1
fi
echo "  ✓ Node $(node -v)"

# 2. Install router
echo ""
echo "[2/5] Installing @100x/open-claude-bridge (provides 'cbridge')..."
if command -v cbridge &> /dev/null; then
  echo "  ✓ cbridge already installed"
else
  if [ "$USE_LOCAL_PACKAGE" = "1" ]; then
    echo "  → installing from local source: $PACK_DIR/router"
    npm install -g "$PACK_DIR/router"
  else
    # Until the package is published, fall back to local install with a notice.
    if npm view @100x/open-claude-bridge version >/dev/null 2>&1; then
      npm install -g @100x/open-claude-bridge
    else
      echo "  ! @100x/open-claude-bridge not on npm yet — installing from local source"
      npm install -g "$PACK_DIR/router"
    fi
  fi
  echo "  ✓ Installed"
fi

# 3. Choose preset + drop config
echo ""
echo "[3/5] Configuring ~/.claude-bridge/..."
mkdir -p "$HOME_CCR"

if [ -z "$PRESET" ]; then
  echo "  Choose a preset:"
  echo "    1) openrouter   — OpenRouter only (default; Kimi K2 + Qwen + DeepSeek)"
  echo "    2) hybrid       — Sonnet/Opus default, local Ollama for background"
  echo "    3) local-first  — Ollama default, OpenRouter for long-context"
  echo "    4) free         — OpenRouter free-tier models with Ollama fallback"
  read -p "  Enter 1-4 [1]: " choice
  case "${choice:-1}" in
    1|"") PRESET="openrouter" ;;
    2)    PRESET="hybrid" ;;
    3)    PRESET="local-first" ;;
    4)    PRESET="free" ;;
    *)    echo "  ! Invalid choice; defaulting to openrouter"; PRESET="openrouter" ;;
  esac
fi

PRESET_FILE="$PACK_DIR/router/presets/$PRESET.json"
if [ ! -f "$PRESET_FILE" ]; then
  echo "  ✗ Unknown preset: $PRESET (expected one of: openrouter, hybrid, local-first, free)"
  exit 1
fi

if [ -f "$HOME_CCR/config.json" ]; then
  echo "  ! Existing config found. Backing up to config.json.bak"
  cp "$HOME_CCR/config.json" "$HOME_CCR/config.json.bak"
fi
cp "$PRESET_FILE" "$HOME_CCR/config.json"
echo "  ✓ Active preset: $PRESET → $HOME_CCR/config.json"

mkdir -p "$HOME_CCR/extensions" "$HOME_CCR/presets"
cp "$PACK_DIR/router/extensions/"*.js "$HOME_CCR/extensions/"
cp "$PACK_DIR/router/presets/"*.json "$HOME_CCR/presets/"
echo "  ✓ Extensions and presets staged"

# 4. Check for OPENROUTER_API_KEY
echo ""
echo "[4/5] Checking OPENROUTER_API_KEY..."
if [ -z "${OPENROUTER_API_KEY:-}" ]; then
  echo "  ! OPENROUTER_API_KEY not set in your environment."
  echo ""
  echo "  Get a key from https://openrouter.ai (free tier works)"
  echo "  Then add this to $SHELL_RC:"
  echo ""
  echo "      export OPENROUTER_API_KEY=\"sk-or-...\""
  echo ""
  echo "  Then run: source $SHELL_RC"
else
  echo "  ✓ OPENROUTER_API_KEY is set"
fi

# 5. Optional: copy project template
echo ""
echo "[5/5] Project template..."
read -p "  Copy project-template into the CURRENT directory ($PWD)? [y/N] " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
  if [ -f "./CLAUDE.md" ] || [ -d "./.claude" ]; then
    echo "  ! CLAUDE.md or .claude/ already exists in $PWD. Skipping to avoid overwrite."
  else
    cp "$PACK_DIR/project-template/CLAUDE.md" ./CLAUDE.md
    cp -r "$PACK_DIR/project-template/.claude" ./.claude
    chmod +x ./.claude/hooks/*.sh 2>/dev/null || true
    echo "  ✓ Copied CLAUDE.md and .claude/ into $PWD"
  fi
else
  echo "  Skipped. You can copy manually later:"
  echo "    cp $PACK_DIR/project-template/CLAUDE.md ."
  echo "    cp -r $PACK_DIR/project-template/.claude ."
fi

echo ""
echo "Done."
echo ""
echo "Next steps:"
echo "  1. Set OPENROUTER_API_KEY (if you haven't): see step 4 above"
echo "  2. Start the router:    cbridge start"
echo "  3. Open Claude Code:    cbridge code"
echo "  4. Switch preset later: cbridge preset use <openrouter|hybrid|local-first|free>"
echo "  5. Sanity check:        cbridge doctor"
echo ""
echo "If anything broke, see the troubleshooting table in README.md"
echo ""
