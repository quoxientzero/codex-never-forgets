#!/bin/bash
# setup.sh — install codex-never-forgets: exporter + backfill + recall + periodic capture.
set -e

HOOKS="$HOME/.codex/hooks"
SKILLS="$HOME/.codex/skills"
HERE="$(cd "$(dirname "$0")" && pwd)"

echo "=== codex-never-forgets setup ==="

# 1. QMD
if ! command -v qmd &>/dev/null; then
  echo "Installing QMD..."; npm install -g @tobilu/qmd
fi

# 2. Exporter
mkdir -p "$HOOKS"
cp "$HERE/codex-export.py" "$HOOKS/codex-export.py"
echo "✓ exporter → $HOOKS/codex-export.py"

# 3. Backfill existing sessions
echo "Backfilling Codex sessions..."
python3 "$HOOKS/codex-export.py" --backfill
qmd update && qmd embed
echo "✓ vault indexed"

# 4. Recall skill
mkdir -p "$SKILLS"
cp -r "$HERE/recall" "$SKILLS/recall"
echo "✓ recall skill → $SKILLS/recall"

# 5. Periodic capture wrapper (reindex only when something changed)
cat > "$HOOKS/codex-export-cron.sh" <<'EOF'
#!/bin/bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
LOG="$HOME/.codex/hooks/codex-export.log"
out=$(python3 "$HOME/.codex/hooks/codex-export.py" --backfill 2>&1)
echo "$(date '+%F %T') $(echo "$out" | tail -1)" >> "$LOG"
if echo "$out" | grep -q 'Exported:'; then
  qmd update >> "$LOG" 2>&1; qmd embed >> "$LOG" 2>&1
  echo "$(date '+%F %T') reindexed QMD" >> "$LOG"
fi
EOF
chmod +x "$HOOKS/codex-export-cron.sh"

# 6. launchd agent (macOS) — every 30 min
if [[ "$OSTYPE" == darwin* ]]; then
  PLIST="$HOME/Library/LaunchAgents/com.codex-never-forgets.export.plist"
  sed "s#__HOME__#$HOME#g" "$HERE/examples/launchd.plist.template" > "$PLIST"
  launchctl unload "$PLIST" 2>/dev/null || true
  launchctl load "$PLIST"
  echo "✓ launchd agent loaded (every 30 min)"
else
  echo "Non-macOS: add a cron entry for $HOOKS/codex-export-cron.sh (e.g. */30 * * * *)."
fi

echo ""
echo "Done. New Codex sessions auto-capture into ~/.claude/vault/sessions and are searchable via qmd / /recall."
