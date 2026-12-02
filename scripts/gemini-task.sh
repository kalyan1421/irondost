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
# Read-only access to skill guides Gemini loads on its own (e.g. nestjs-best-practices); no edits there.
allow += [f"{t}({d}/**)" for t in ["read_file", "list_directory", "glob"] for d in [home + "/.agents/skills", home + "/.gemini/skills"]]
print(json.dumps({"permissions": {"allow": allow}}))' "$WT")

# Skill folders must be in the workspace for the read-only skill rules to match (tested 2 Dec 2026).
SKILL_DIRS=()
for d in "$HOME/.agents/skills" "$HOME/.gemini/skills"; do [[ -d "$d" ]] && SKILL_DIRS+=(--add-dir "$d"); done
cd "$WT"
"$AGY" -p "Do the task described in the file $TASK in this repository root. Read it first, then the files it lists. Edit files directly. You cannot run shell commands; do not try. When finished, list the files you changed." \
  --mode accept-edits --model "$MODEL" --print-timeout "${LIMIT}s" --add-dir "$WT" "${SKILL_DIRS[@]}" --settings "$SETTINGS"
echo "--- changed files"
git -C "$WT" status --short
