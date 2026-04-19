#!/usr/bin/env bash
# project-brain.sh — Generate a compact .brain.md map of a project directory.
# Usage: ./project-brain.sh [directory] [output-file]
# Defaults: directory=., output=.brain.md
#
# Produces a single file containing:
#   - File tree (depth-limited, noise filtered)
#   - Entry points and config files
#   - Key file signatures (exports, classes, functions)
#   - Dependency summary
#   - Line counts by extension
#
# Reading this one file replaces 20+ glob/grep calls per session.

set -euo pipefail

DIR="${1:-.}"
OUT="${2:-${DIR}/.brain.md}"
DIR="$(cd "$DIR" && pwd)"
PROJECT_NAME="$(basename "$DIR")"
TIMESTAMP="$(date '+%Y-%m-%d %H:%M')"

# ── Helpers ──────────────────────────────────────────────────────────────────

count_lines() {
  find "$DIR" -name "$1" -not -path '*/node_modules/*' -not -path '*/.git/*' \
    -not -path '*/venv/*' -not -path '*/__pycache__/*' -not -path '*/dist/*' \
    -not -path '*/build/*' -not -path '*/.next/*' -not -path '*/target/*' \
    -exec cat {} + 2>/dev/null | wc -l | tr -d ' '
}

# ── File Tree ────────────────────────────────────────────────────────────────

generate_tree() {
  if command -v tree &>/dev/null; then
    tree "$DIR" -L 3 --dirsfirst --noreport \
      -I 'node_modules|.git|venv|__pycache__|dist|build|.next|target|.venv|.mypy_cache|.pytest_cache|.tox|*.pyc|.DS_Store|.env' \
      2>/dev/null | head -80
  else
    find "$DIR" -maxdepth 3 \
      -not -path '*/node_modules/*' -not -path '*/.git/*' \
      -not -path '*/venv/*' -not -path '*/__pycache__/*' \
      -not -path '*/dist/*' -not -path '*/build/*' \
      -not -path '*/.next/*' -not -path '*/target/*' \
      | head -80 | sort
  fi
}

# ── Entry Points & Config ───────────────────────────────────────────────────

find_entry_points() {
  local entries=()
  for f in package.json pyproject.toml Cargo.toml go.mod Makefile Dockerfile \
           docker-compose.yml docker-compose.yaml .env.example \
           tsconfig.json vite.config.ts vite.config.js next.config.js next.config.ts \
           webpack.config.js rollup.config.js tailwind.config.js tailwind.config.ts \
           setup.py setup.cfg requirements.txt Pipfile poetry.lock \
           main.py app.py manage.py main.go main.rs lib.rs mod.rs \
           index.ts index.js src/index.ts src/index.js src/main.ts src/main.tsx \
           src/App.tsx src/App.jsx; do
    if [[ -f "$DIR/$f" ]]; then
      entries+=("$f")
    fi
  done
  printf '%s\n' "${entries[@]}" 2>/dev/null || true
}

# ── Dependency Summary ──────────────────────────────────────────────────────

extract_deps() {
  # package.json
  if [[ -f "$DIR/package.json" ]]; then
    echo "### npm (package.json)"
    python3 -c "
import json, sys
try:
    pkg = json.load(open('$DIR/package.json'))
    deps = list(pkg.get('dependencies', {}).keys())
    dev = list(pkg.get('devDependencies', {}).keys())
    if deps: print('deps: ' + ', '.join(deps[:20]) + ('...' if len(deps) > 20 else ''))
    if dev: print('dev:  ' + ', '.join(dev[:15]) + ('...' if len(dev) > 15 else ''))
except: pass
" 2>/dev/null
    echo ""
  fi

  # requirements.txt
  if [[ -f "$DIR/requirements.txt" ]]; then
    echo "### pip (requirements.txt)"
    grep -v '^\s*#' "$DIR/requirements.txt" | grep -v '^\s*$' | head -20 | sed 's/^/- /'
    echo ""
  fi

  # pyproject.toml
  if [[ -f "$DIR/pyproject.toml" ]]; then
    echo "### pyproject.toml"
    grep -A 50 '^\[project\]' "$DIR/pyproject.toml" 2>/dev/null | \
      grep -A 30 'dependencies' | head -20 | sed 's/^/  /'
    echo ""
  fi

  # go.mod
  if [[ -f "$DIR/go.mod" ]]; then
    echo "### go.mod"
    grep -E '^\t' "$DIR/go.mod" 2>/dev/null | head -15 | sed 's/^/- /'
    echo ""
  fi

  # Cargo.toml
  if [[ -f "$DIR/Cargo.toml" ]]; then
    echo "### Cargo.toml"
    grep -A 30 '^\[dependencies\]' "$DIR/Cargo.toml" 2>/dev/null | \
      grep -v '^\[' | head -15 | sed 's/^/- /'
    echo ""
  fi
}

# ── File Signatures ─────────────────────────────────────────────────────────

extract_signatures() {
  # Find key source files (not test files, not config)
  local files
  files=$(find "$DIR" -maxdepth 4 \
    \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' \
       -o -name '*.py' -o -name '*.go' -o -name '*.rs' -o -name '*.java' \
       -o -name '*.rb' -o -name '*.php' \) \
    -not -path '*/node_modules/*' -not -path '*/.git/*' \
    -not -path '*/venv/*' -not -path '*/__pycache__/*' \
    -not -path '*/dist/*' -not -path '*/build/*' \
    -not -path '*/.next/*' -not -path '*/target/*' \
    -not -name '*.test.*' -not -name '*.spec.*' \
    -not -name '*.d.ts' \
    2>/dev/null | head -30)

  for f in $files; do
    local rel="${f#$DIR/}"
    local lines
    lines=$(wc -l < "$f" | tr -d ' ')
    echo "#### $rel ($lines lines)"

    # Extract exports, classes, functions, interfaces, types
    grep -n -E '^(export |def |func |fn |class |interface |type |pub |const |function |module )' "$f" 2>/dev/null | head -15 | sed 's/^/  /'

    echo ""
  done
}

# ── Line Count Summary ──────────────────────────────────────────────────────

line_summary() {
  local total=0
  for ext in '*.ts' '*.tsx' '*.js' '*.jsx' '*.py' '*.go' '*.rs' '*.java' \
             '*.rb' '*.php' '*.css' '*.scss' '*.html' '*.vue' '*.svelte'; do
    local c
    c=$(count_lines "$ext")
    if [[ "$c" -gt 0 ]]; then
      printf "%-12s %6s lines\n" "$ext" "$c"
      total=$((total + c))
    fi
  done
  echo "─────────────────────"
  printf "%-12s %6s lines\n" "TOTAL" "$total"
}

# ── Build the brain ─────────────────────────────────────────────────────────

{
  cat <<HEADER
---
project: $PROJECT_NAME
generated: $TIMESTAMP
path: $DIR
---

# $PROJECT_NAME — Brain Map

> Auto-generated project index. Read this instead of running glob/grep.
> Regenerate: \`~/.claude/tools/brain/project-brain.sh $DIR\`

## File Tree

\`\`\`
$(generate_tree)
\`\`\`

## Entry Points & Config

$(find_entry_points | sed 's/^/- /')

## Dependencies

$(extract_deps)

## Line Count Summary

\`\`\`
$(line_summary)
\`\`\`

## Key File Signatures

$(extract_signatures)
HEADER
} > "$OUT"

echo "Brain generated: $OUT ($(wc -l < "$OUT" | tr -d ' ') lines)"
