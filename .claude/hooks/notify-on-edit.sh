#!/usr/bin/env bash
# notify-on-edit.sh
# Post-tool-use hook for Edit/Write/MultiEdit. Non-blocking.
# Logs every file edit to .claude/edit-log.txt with timestamp.
#
# This is a TEMPLATE. Customize the notification logic for your team:
#   - Pipe to Slack via webhook
#   - Run a linter and report results
#   - Trigger your test suite
#   - Push a desktop notification

set -euo pipefail

INPUT=$(cat)

# Extract relevant fields from the hook input
TOOL_NAME=$(echo "$INPUT" | python3 -c "import sys, json; print(json.load(sys.stdin).get('tool_name', 'unknown'))" 2>/dev/null || echo "unknown")
FILE_PATH=$(echo "$INPUT" | python3 -c "import sys, json; d = json.load(sys.stdin); print(d.get('tool_input', {}).get('file_path', d.get('tool_input', {}).get('path', 'unknown')))" 2>/dev/null || echo "unknown")
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Log to .claude/edit-log.txt
LOG_FILE=".claude/edit-log.txt"
mkdir -p "$(dirname "$LOG_FILE")"
echo "[$TIMESTAMP] $TOOL_NAME → $FILE_PATH" >> "$LOG_FILE"

# --- OPTIONAL EXTENSIONS (uncomment as needed) ---

# Run a linter on the file (uncomment for JS/TS projects)
# if [[ "$FILE_PATH" == *.ts || "$FILE_PATH" == *.tsx || "$FILE_PATH" == *.js ]]; then
#   npx eslint "$FILE_PATH" --quiet 2>&1 | head -20
# fi

# Run a formatter (uncomment if you use one)
# if [[ "$FILE_PATH" == *.py ]]; then
#   ruff format "$FILE_PATH" 2>/dev/null || true
# fi

# Slack notification (uncomment and set SLACK_WEBHOOK_URL)
# if [ -n "${SLACK_WEBHOOK_URL:-}" ]; then
#   curl -s -X POST -H 'Content-type: application/json' \
#     --data "{\"text\":\"Claude edited $FILE_PATH\"}" \
#     "$SLACK_WEBHOOK_URL" > /dev/null 2>&1 || true
# fi

# Desktop notification (Mac)
# if command -v osascript &> /dev/null; then
#   osascript -e "display notification \"$FILE_PATH\" with title \"Claude edit\""
# fi

# Always exit 0 — this hook is non-blocking
exit 0
