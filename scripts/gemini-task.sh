#!/usr/bin/env bash
# Run a Gemini coding task in its own git worktree (same set-up as PDF Academy, adopted 1 Dec 2026: Gemini edits a branch, Claude verifies).
# Gemini may read and edit files ONLY inside the worktree; it cannot run shell commands (headless denies them).
# Claude then runs lint/tests/smoke scripts, reviews the diff, and merges only what passes.
#
#   scripts/gemini-task.sh <worktree-dir> <task-file-inside-worktree> [model] [timeout-seconds]
set -euo pipefail
WT="$(cd "$1" && pwd)"
TASK="$2"
MODEL="${3:-gemini-4-carbon-high}"
LIMIT="${4:-1700}"
AGY="${AGY:-$HOME/.gemini/bin/agy}"
[[ -f "$WT/$TASK" ]] || { echo "task file $WT/$TASK not found" >&2; exit 2; }

SETTINGS=$(python3 -c '
import json, sys
w = sys.argv[1]
tools = ["read_file","list_directory","glob","grep","search_file_content","read_many_files",
         "write_file","edit_file","replace","create_file"]
# Both patterns are needed (Gemini reads by absolute path). Tested 2 Dec 2026: nested reads/edits inside
# the worktree work; reads outside it (main repo, _secrets) are denied.
home = __import__("os").path.expanduser("~")
allow = [f"{t}({p})" for t in tools for p in ["./**", w + "/**"]]
# Read-only access to every skill Claude has (Claude, agents, Gemini, plugin marketplaces) and the index (~/.gemini/skills/INDEX.md)
# ~/.gemini/bin/gemini-skills-index.py builds of them; no edits there. Added 3 Dec 2026.
dirs = [home + "/.claude/skills", home + "/.agents/skills", home + "/.gemini/skills", home + "/.claude/plugins/marketplaces",
        home + "/.claude/references", home + "/.agents/references",
        home + "/.pub-cache/hosted/pub.dev",  # skills link to shared checklists here; pub.dev: read-only Dart package source (added 9 Dec 2026, G32 run stopped without it)
        home + "/.gemini/antigravity-cli/builtin/skills", home + "/Development/flutter/packages"]  # Gemini built-in skills and Flutter SDK source, read-only (added 10 Dec 2026, G38 runs stopped without them)
allow += [f"{t}({d}/**)" for t in ["read_file", "read_many_files", "list_directory", "glob", "grep"] for d in dirs]
print(json.dumps({"permissions": {"allow": allow}}))' "$WT")

# Skill folders must be in the workspace for the read-only skill rules to match (tested 2 Dec 2026).
# Rebuild the skills index first so new skills show up.
python3 -I "$HOME/.gemini/bin/gemini-skills-index.py" >/dev/null 2>&1 || echo "warning: skills index not rebuilt" >&2
SKILL_DIRS=()
for d in "$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.gemini/skills" "$HOME/.claude/plugins/marketplaces" "$HOME/.claude/references" "$HOME/.agents/references" "$HOME/.pub-cache/hosted/pub.dev" "$HOME/.gemini/antigravity-cli/builtin/skills" "$HOME/Development/flutter/packages"; do [[ -d "$d" ]] && SKILL_DIRS+=(--add-dir "$d"); done
cd "$WT"
PROMPT="Do the task described in the file $TASK in this repository root. Read it first, then the files it lists.
Before you write code, read $HOME/.gemini/skills/INDEX.md. Open in full and follow every skill under 'Always for coding tasks', the ones listed for the stack you touch, and any other skill in the index whose description fits the task (for example a library or framework skill). These are the same skills Claude uses; treat them as the house rules. If a skill links to a file that is missing or outside the folders you can read, skip it and carry on; never stop the task for it.
Work in small steps: understand the existing code and its tests first, write or update tests alongside each change, keep the diff to what the brief asks, and re-read your diff for bugs, edge cases and security before you stop.
Edit files directly. You cannot run shell commands; do not try. When finished, list the files you changed and the skills you used, and add a 'Skills used' line to your notes file if the brief asks for one."
"$AGY" -p "$PROMPT" \
  --mode accept-edits --model "$MODEL" --print-timeout "${LIMIT}s" --add-dir "$WT" "${SKILL_DIRS[@]}" --settings "$SETTINGS"
echo "--- changed files"
git -C "$WT" status --short
