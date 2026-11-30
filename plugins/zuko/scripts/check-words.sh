#!/usr/bin/env bash
# PostToolUse[Write|Edit] hook: tell Claude which added lines of a shape or spec
# use a hard word, and which Interface or Approach of a new one tells no story,
# so it fixes them before the user reads the doc (D178, D189).
# Exit 2 puts stderr in front of Claude in the same turn.
set -uo pipefail

file=$(python3 -I -c 'import json,sys; [s.reconfigure(encoding="utf-8", errors="surrogateescape", newline="\n") for s in (sys.stdin, sys.stdout)]; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null) || exit 0
[ -f "$file" ] || exit 0
dir="${CLAUDE_PROJECT_DIR:-$PWD}"

here=$(dirname "${BASH_SOURCE[0]}")

if ! found=$(python3 "$here/lib/words.py" check "$dir" "$file" 2>&1); then
  echo "Word check could not run: $found" >&2
  exit 2
fi
# A new shape or spec tells each Interface and Approach as a story (D189).
if ! story=$(python3 "$here/lib/goal.py" story "$dir" "$file" 2>&1); then
  echo "Story check could not run: $story" >&2
  exit 2
fi
story=$(grep -v $'^note\t' <<<"$story")
[ -n "$found$story" ] || exit 0
rel=$(python3 -I -c 'import os,sys; [s.reconfigure(encoding="utf-8", errors="surrogateescape", newline="\n") for s in (sys.stdin, sys.stdout)]; print(os.path.relpath(sys.argv[1], sys.argv[2]).replace(os.sep, "/"))' "$file" "$dir")

{
  if [ -n "$found" ]; then
    echo "Word check: $rel"
    while IFS=$'\t' read -r _ line message; do
      echo "- line $line: $message"
    done <<<"$found"
    echo "Fix these lines now. The check reads only the lines that this work added."
  fi
  if [ -n "$story" ]; then
    echo "Story check: $rel"
    while IFS=$'\t' read -r _ message; do
      echo "- $message"
    done <<<"$story"
    echo "Fix these now. The check reads only docs that are new on this branch."
  fi
} >&2
exit 2
