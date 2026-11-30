#!/usr/bin/env bash
# Builds the seeded invoice-api repos for the scale-lens run. Each repo has
# base on main, then branch feat/ledger-export with one patch on top:
#   planted  planted.patch: a query for each invoice, a refund race, and a
#            dict of rendered invoices that only grows, with no tests
#   clean    clean.patch: the same three features written the safe way, and
#            a test for each one
#   noload   planted, with the Load row taken out of the spec on main
# Usage: build.sh <dir>   -- dir must not exist yet
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dest=${1:?usage: build.sh <dir>}
if [ -e "$dest" ]; then
  echo "build.sh: $dest already exists" >&2
  exit 1
fi
mkdir -p "$dest"

# No global or system config, so an excludes file, a template or an alias on
# the machine cannot change what gets committed. The identity, signing and
# hooks are pinned too, and init takes no template.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
g() {
  git -C "$repo" -c user.name=Tester -c user.email=t@example.com \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"
}
layer() {    # layer <commit subject>
  g add -A
  g commit -q -m "$1"
}
seed() {     # seed <repo> <patch> [noload]
  repo=$dest/$1
  mkdir "$repo"
  cp -R "$here/base/." "$repo/"
  if [ "${3:-}" = noload ]; then
    spec=$repo/docs/specs/ledger-export.md
    grep -v '^| \*\*Load\*\*' "$spec" >"$spec.tmp"
    mv "$spec.tmp" "$spec"
  fi
  g init -q -b main --template=
  layer "feat: invoice api with the ledger export"
  g switch -q -c feat/ledger-export
  g apply "$here/$2"
  layer "feat: ledger export with payments, refunds and invoice pages"
}

seed planted planted.patch
seed clean clean.patch
seed noload planted.patch noload
