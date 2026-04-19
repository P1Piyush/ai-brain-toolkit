#!/usr/bin/env bash
# scratchpad.sh — In-session note system to avoid re-running expensive searches.
# Usage:
#   ./scratchpad.sh write <key> <value>   — Save a finding
#   ./scratchpad.sh read [key]            — Read one or all notes
#   ./scratchpad.sh list                  — List all keys
#   ./scratchpad.sh delete <key>          — Remove a note
#   ./scratchpad.sh clear                 — Clear all notes
#   ./scratchpad.sh search <pattern>      — Search notes by pattern
#
# Notes persist in ~/.claude/scratchpad/ as flat files.
# Each file is tiny — reading all notes costs fewer tokens than
# re-running a single broad grep.

set -euo pipefail

PAD_DIR="$HOME/.claude/scratchpad"
mkdir -p "$PAD_DIR"

cmd="${1:-help}"
shift || true

case "$cmd" in
  write|w|add)
    KEY="${1:?Usage: scratchpad.sh write <key> <value...>}"
    shift
    VALUE="$*"
    if [[ -z "$VALUE" ]]; then
      # Read from stdin if no inline value
      VALUE="$(cat)"
    fi
    TIMESTAMP="$(date '+%Y-%m-%d %H:%M')"
    cat > "$PAD_DIR/$KEY.md" <<EOF
---
key: $KEY
updated: $TIMESTAMP
---
$VALUE
EOF
    echo "Saved: $KEY"
    ;;

  read|r|get)
    KEY="${1:-}"
    if [[ -z "$KEY" ]]; then
      # Read all notes
      for f in "$PAD_DIR"/*.md; do
        [[ -f "$f" ]] || continue
        echo "━━━ $(basename "$f" .md) ━━━"
        cat "$f"
        echo ""
      done
    else
      if [[ -f "$PAD_DIR/$KEY.md" ]]; then
        cat "$PAD_DIR/$KEY.md"
      else
        echo "Not found: $KEY"
        exit 1
      fi
    fi
    ;;

  list|ls)
    for f in "$PAD_DIR"/*.md; do
      [[ -f "$f" ]] || { echo "(empty)"; exit 0; }
      basename "$f" .md
    done
    ;;

  delete|rm)
    KEY="${1:?Usage: scratchpad.sh delete <key>}"
    rm -f "$PAD_DIR/$KEY.md"
    echo "Deleted: $KEY"
    ;;

  clear)
    rm -f "$PAD_DIR"/*.md
    echo "Scratchpad cleared"
    ;;

  search|s|grep)
    PATTERN="${1:?Usage: scratchpad.sh search <pattern>}"
    grep -rl "$PATTERN" "$PAD_DIR"/*.md 2>/dev/null | while read -r f; do
      echo "━━━ $(basename "$f" .md) ━━━"
      grep --color=never -n "$PATTERN" "$f"
      echo ""
    done
    ;;

  help|--help|-h)
    head -12 "$0" | tail -10
    ;;

  *)
    echo "Unknown command: $cmd" >&2
    echo "Run with --help for usage" >&2
    exit 1
    ;;
esac
