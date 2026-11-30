#!/usr/bin/env bash
# Builds the seeded invoice-api repos for the smell-list run. main is
# scale-lens's base with layer/ on top. Each repo then has branch
# feat/exporter-totals with its patches on top:
#   planted  smells.patch: 7 smells, and refund_invoice grown from 10 lines
#            to 18, which is not a smell
#   ruled    planted, then rule.patch: a CLAUDE.md that lets each exporter
#            keep its own formatting code
#   clean    clean.patch: only the refund_invoice growth, with the spec on
#            main cut down to it (clean-spec.md)
# Usage: build.sh <dir>   -- dir must not exist yet
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
base=$here/../scale-lens/base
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
seed() {     # seed <repo> <patch>...
  repo=$dest/$1
  shift
  mkdir "$repo"
  cp -R "$base/." "$repo/"
  cp -R "$here/layer/." "$repo/"
  if [ "$1" = clean.patch ]; then
    cp "$here/clean-spec.md" "$repo/docs/specs/exporter-totals.md"
  fi
  g init -q -b main --template=
  layer "feat: invoice api with payments, statuses and exporters"
  g switch -q -c feat/exporter-totals
  for patch in "$@"; do
    g apply "$here/$patch"
    case $patch in
      smells.patch) layer "feat: exporter totals, disputed invoices and payment details" ;;
      rule.patch) layer "docs: each exporter keeps its own formatting code" ;;
      clean.patch) layer "feat: say how much is left when a refund is too large" ;;
    esac
  done
}

seed planted smells.patch
seed ruled smells.patch rule.patch
seed clean clean.patch
