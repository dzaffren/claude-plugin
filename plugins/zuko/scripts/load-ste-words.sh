#!/usr/bin/env bash
# SessionStart hook: say whether the word check reads the user's STE words
# file (D181). Never blocks a session: every state exits 0.
set -uo pipefail

if ! line=$(python3 "$(dirname "${BASH_SOURCE[0]}")/lib/words.py" status 2>/dev/null); then
  echo "STE words file: the status check could not run."
  exit 0
fi
echo "$line"
exit 0
