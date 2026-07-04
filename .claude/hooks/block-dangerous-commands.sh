#!/usr/bin/env bash
# block-dangerous-commands.sh
# Pre-tool-use hook for the Bash tool. Blocks dangerous commands.
#
# Reads JSON from stdin (Claude Code hook input format).
# Returns exit 0 to allow, exit 1 to block (with reason on stderr).
#
# Edit the patterns below for your project. Better to over-block than under-block —
# Claude can always ask the user to run a blocked command manually.

set -euo pipefail

INPUT=$(cat)

# Extract the command being run. Hook input includes tool_input.command for the Bash tool.
COMMAND=$(echo "$INPUT" | python3 -c "import sys, json; d = json.load(sys.stdin); print(d.get('tool_input', {}).get('command', ''))" 2>/dev/null || echo "")

if [ -z "$COMMAND" ]; then
  exit 0
fi

# --- BLOCK PATTERNS ---
# Each line is a regex. If the command matches, it's blocked.

block_with_reason() {
  echo "BLOCKED by .claude/hooks/block-dangerous-commands.sh: $1" >&2
  echo "Command attempted: $COMMAND" >&2
  echo "If you're sure, run it manually outside Claude Code." >&2
  exit 1
}

# Filesystem destruction
case "$COMMAND" in
  *"rm -rf /"*|*"rm -rf ~/"*|*"rm -rf /*"*|*"rm -fr /"*)
    block_with_reason "rm -rf on root or home directory"
    ;;
  *"rm -rf ."*|*"rm -rf ./"*)
    block_with_reason "rm -rf on current directory or its parent"
    ;;
esac

# Git footguns
case "$COMMAND" in
  *"git push --force"*|*"git push -f "*|*"git push -f"*)
    # Allow --force-with-lease, which is the safe variant
    if [[ "$COMMAND" != *"--force-with-lease"* ]]; then
      block_with_reason "git push --force without --force-with-lease (use --force-with-lease instead)"
    fi
    ;;
  *"git reset --hard origin"*|*"git reset --hard HEAD~"*)
    block_with_reason "destructive git reset --hard. Use git restore or stash instead."
    ;;
  *"git clean -fdx"*|*"git clean -fxd"*)
    block_with_reason "git clean with -x flag deletes untracked AND ignored files (env files, secrets, etc.)"
    ;;
esac

# Database destruction
case "$COMMAND" in
  *"DROP TABLE"*|*"DROP DATABASE"*|*"TRUNCATE TABLE"*|*"DELETE FROM"*)
    block_with_reason "destructive SQL detected. Run migrations through your migration tool, not raw SQL."
    ;;
  *"redis-cli FLUSHALL"*|*"redis-cli FLUSHDB"*)
    block_with_reason "Redis FLUSH command would wipe data."
    ;;
esac

# Production / cloud footguns
case "$COMMAND" in
  *"kubectl delete namespace"*|*"kubectl delete pv"*)
    block_with_reason "destructive kubectl command on namespace or persistent volume"
    ;;
  *"aws s3 rm"*"--recursive"*|*"aws s3 rb"*)
    block_with_reason "recursive S3 deletion or bucket removal"
    ;;
  *"terraform destroy"*)
    block_with_reason "terraform destroy. Run manually after confirming what will be destroyed."
    ;;
esac

# Credential / secret exposure
case "$COMMAND" in
  *"cat ~/.aws/credentials"*|*"cat ~/.ssh/id_"*|*"cat .env"*)
    block_with_reason "reading credential or secret file. Tell Claude what you need from it instead."
    ;;
esac

# Allow everything else
exit 0
