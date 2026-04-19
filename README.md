# AI Brain Toolkit

Token-saving infrastructure for AI coding agents. Works with **Claude Code** and **Google Antigravity** (Gemini CLI).

These scripts reduce token consumption by 60-80% on common codebase exploration tasks by generating compact indexes, structural file digests, and session-level scratchpads — so your AI agent reads one small file instead of running 20+ search commands.

## What's Inside

### `project-brain.sh`

Scans any project directory and generates a single `.brain.md` file containing the file tree, entry points, config files, dependencies, line counts by extension, and key function/class signatures. Your agent reads this one file at the start of a session instead of spending tokens on glob, grep, and file reads to discover the same information.

```bash
./brain/project-brain.sh /path/to/project
# Output: /path/to/project/.brain.md
```

### `file-digest.sh`

Extracts the structural skeleton of a source file — imports, exports, function and class declarations, and TODO/FIXME markers. Costs roughly 20% of the tokens compared to reading the full file, and is usually enough to understand what a file provides and what it depends on.

Supports TypeScript, JavaScript, Python, Go, Rust, Java, Kotlin, Ruby, and PHP.

```bash
./brain/file-digest.sh /path/to/file.ts
# Prints digest to stdout

./brain/file-digest.sh /path/to/file.ts /tmp/digest.md
# Writes to file
```

### `scratchpad.sh`

A lightweight key-value note system for in-session findings. When your agent discovers something during exploration (like "the auth middleware lives in `src/middleware/auth.ts`" or "the DB uses Prisma with PostgreSQL"), it writes a note. If it needs that fact again later, it reads a tiny file instead of re-running the original search.

```bash
./brain/scratchpad.sh write db-schema "users table has id, email, name, created_at"
./brain/scratchpad.sh read db-schema
./brain/scratchpad.sh read              # read all notes
./brain/scratchpad.sh list              # list all keys
./brain/scratchpad.sh search "users"    # search across notes
./brain/scratchpad.sh delete db-schema
./brain/scratchpad.sh clear             # clear all notes
```

## Install

### Quick Install

```bash
git clone https://github.com/P1Piyush/ai-brain-toolkit.git
cd ai-brain-toolkit
./install.sh
```

### What the installer does

It copies the three scripts to the right location based on which agents you have installed:

| Agent | Install path |
|-------|-------------|
| Claude Code | `~/.claude/tools/brain/` |
| Google Antigravity | `~/.gemini/antigravity/tools/brain/` |

If both are detected, it installs to both. The installer also adds a `.gitignore` entry so generated `.brain.md` files don't get committed to your projects.

### Manual Install

Copy the `brain/` directory wherever you like and make the scripts executable:

```bash
cp -r brain/ ~/.claude/tools/brain/
chmod +x ~/.claude/tools/brain/*.sh
```

## How It Saves Tokens

| Operation | Without toolkit | With toolkit | Savings |
|-----------|----------------|--------------|---------|
| Understand project structure | 5-8 glob/grep calls (~3000 tokens) | Read `.brain.md` (~600 tokens) | ~80% |
| Understand a 400-line file | Full read (~2000 tokens) | Digest (~400 tokens) | ~80% |
| Recall a finding from earlier | Re-run search (~1500 tokens) | Read scratchpad note (~100 tokens) | ~93% |
| Start a new session on known project | Full re-exploration (~5000 tokens) | Read cached `.brain.md` (~600 tokens) | ~88% |

## Usage Tips

Run `project-brain.sh` on a project the first time you work on it. The `.brain.md` file persists between sessions, so your agent can skip the discovery phase entirely on return visits. Regenerate it when the project structure changes significantly.

Use `file-digest.sh` before reading a full file. If the digest gives you enough context (which file provides what, what it imports), you don't need the full read. Reserve full reads for when you need to understand implementation details.

The scratchpad is session-scoped by convention — run `scratchpad.sh clear` at the start of a new task to avoid stale notes.

## Add to Your Agent's Instructions

### Claude Code (CLAUDE.md)

```markdown
## Token Saving
- Before exploring a project, check for `.brain.md`. If missing, run `~/.claude/tools/brain/project-brain.sh .`
- Before reading a large file, run `~/.claude/tools/brain/file-digest.sh <file>` first
- Write important findings to scratchpad: `~/.claude/tools/brain/scratchpad.sh write <key> <value>`
```

### Antigravity (GEMINI.md or system instructions)

```markdown
## Token Saving
- Before exploring a project, check for `.brain.md`. If missing, run `~/.gemini/antigravity/tools/brain/project-brain.sh .`
- Before reading a large file, run `~/.gemini/antigravity/tools/brain/file-digest.sh <file>` first
- Write important findings to scratchpad: `~/.gemini/antigravity/tools/brain/scratchpad.sh write <key> <value>`
```

## License

MIT
