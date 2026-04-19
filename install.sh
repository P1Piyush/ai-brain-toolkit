#!/usr/bin/env bash
# install.sh — Install AI Brain Toolkit for Claude Code and/or Google Antigravity.
# Detects which agents are installed and copies scripts to the right location.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BRAIN_SRC="$SCRIPT_DIR/brain"

installed=0

# ── Claude Code ──────────────────────────────────────────────────────────────

if [[ -d "$HOME/.claude" ]]; then
  CLAUDE_DEST="$HOME/.claude/tools/brain"
  echo "Found Claude Code at ~/.claude"
  mkdir -p "$CLAUDE_DEST"
  cp "$BRAIN_SRC/project-brain.sh" "$CLAUDE_DEST/"
  cp "$BRAIN_SRC/file-digest.sh" "$CLAUDE_DEST/"
  cp "$BRAIN_SRC/scratchpad.sh" "$CLAUDE_DEST/"
  chmod +x "$CLAUDE_DEST"/*.sh
  echo "  Installed to $CLAUDE_DEST"
  installed=$((installed + 1))
else
  echo "Claude Code not found (no ~/.claude directory), skipping"
fi

# ── Google Antigravity ───────────────────────────────────────────────────────

if [[ -d "$HOME/.gemini/antigravity" ]]; then
  AGY_DEST="$HOME/.gemini/antigravity/tools/brain"
  echo "Found Antigravity at ~/.gemini/antigravity"
  mkdir -p "$AGY_DEST"
  cp "$BRAIN_SRC/project-brain.sh" "$AGY_DEST/"
  cp "$BRAIN_SRC/file-digest.sh" "$AGY_DEST/"
  cp "$BRAIN_SRC/scratchpad.sh" "$AGY_DEST/"
  chmod +x "$AGY_DEST"/*.sh
  echo "  Installed to $AGY_DEST"
  installed=$((installed + 1))
else
  echo "Antigravity not found (no ~/.gemini/antigravity directory), skipping"
fi

# ── Global .gitignore entry ──────────────────────────────────────────────────

GLOBAL_GITIGNORE="$(git config --global core.excludesfile 2>/dev/null || echo "$HOME/.gitignore_global")"

if [[ -z "$GLOBAL_GITIGNORE" ]]; then
  GLOBAL_GITIGNORE="$HOME/.gitignore_global"
  git config --global core.excludesfile "$GLOBAL_GITIGNORE"
fi

touch "$GLOBAL_GITIGNORE"
if ! grep -qF '.brain.md' "$GLOBAL_GITIGNORE" 2>/dev/null; then
  echo "" >> "$GLOBAL_GITIGNORE"
  echo "# AI Brain Toolkit - generated project indexes" >> "$GLOBAL_GITIGNORE"
  echo ".brain.md" >> "$GLOBAL_GITIGNORE"
  echo "  Added .brain.md to global gitignore ($GLOBAL_GITIGNORE)"
fi

# ── Summary ──────────────────────────────────────────────────────────────────

echo ""
if [[ $installed -eq 0 ]]; then
  echo "No supported agents found. You can manually copy the brain/ directory:"
  echo "  cp -r brain/ /your/preferred/location/"
  echo "  chmod +x /your/preferred/location/*.sh"
else
  echo "Done! Installed to $installed agent(s)."
  echo ""
  echo "Quick start:"
  echo "  # Generate a project brain map"
  echo "  project-brain.sh /path/to/your/project"
  echo ""
  echo "  # Get a file digest"
  echo "  file-digest.sh /path/to/file.ts"
  echo ""
  echo "  # Save a finding"
  echo "  scratchpad.sh write my-note \"something important\""
fi
