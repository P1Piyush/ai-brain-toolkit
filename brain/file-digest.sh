#!/usr/bin/env bash
# file-digest.sh — Produce a compact skeleton of a source file.
# Usage: ./file-digest.sh <file> [output-file]
#
# Extracts only the structural elements:
#   - Imports/requires
#   - Exports, classes, functions, interfaces, types
#   - Total line count
#
# Saves ~80% of tokens vs reading the full file when you only need
# to understand what a file provides and depends on.

set -euo pipefail

FILE="${1:?Usage: file-digest.sh <file> [output-file]}"
OUT="${2:-}"

if [[ ! -f "$FILE" ]]; then
  echo "Error: $FILE not found" >&2
  exit 1
fi

BASENAME="$(basename "$FILE")"
LINES="$(wc -l < "$FILE" | tr -d ' ')"
EXT="${BASENAME##*.}"

digest() {
  echo "# Digest: $BASENAME ($LINES lines)"
  echo ""

  # Imports
  local imports
  imports=$(grep -n -E '^(import |from |require\(|use |#include |using )' "$FILE" 2>/dev/null | head -30 || true)
  if [[ -n "$imports" ]]; then
    echo "## Imports"
    echo '```'
    echo "$imports"
    echo '```'
    echo ""
  fi

  # Structural elements
  local structure
  case "$EXT" in
    ts|tsx|js|jsx|mjs|cjs)
      structure=$(grep -n -E '^(export |const |let |var |function |class |interface |type |enum |async function |declare )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    py)
      structure=$(grep -n -E '^(def |class |async def |@|    def |    async def )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    go)
      structure=$(grep -n -E '^(func |type |var |const |package )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    rs)
      structure=$(grep -n -E '^(pub |fn |struct |enum |trait |impl |mod |type |const |static |use )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    java|kt)
      structure=$(grep -n -E '^(public |private |protected |class |interface |enum |fun |val |var |override |abstract |data class |sealed |object )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    rb)
      structure=$(grep -n -E '^(def |class |module |attr_|include |extend )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    php)
      structure=$(grep -n -E '^(class |function |interface |trait |namespace |use |public |private |protected )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
    *)
      structure=$(grep -n -E '^(export |def |func |fn |class |interface |type |pub |const |function |module |struct |enum |trait )' "$FILE" 2>/dev/null | head -40 || true)
      ;;
  esac

  if [[ -n "$structure" ]]; then
    echo "## Structure"
    echo '```'
    echo "$structure"
    echo '```'
    echo ""
  fi

  # Comments that look like section headers or TODOs
  local markers
  markers=$(grep -n -E '(TODO|FIXME|HACK|NOTE|IMPORTANT|SECTION|REGION|# ---|// ---|/\*\*)' "$FILE" 2>/dev/null | head -15 || true)
  if [[ -n "$markers" ]]; then
    echo "## Markers"
    echo '```'
    echo "$markers"
    echo '```'
    echo ""
  fi
}

if [[ -n "$OUT" ]]; then
  digest > "$OUT"
  echo "Digest written: $OUT"
else
  digest
fi
