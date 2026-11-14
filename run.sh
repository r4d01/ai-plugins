#!/usr/bin/env bash
# Clean and regenerate: ./clean.sh, then ./publish.sh (build and offer a commit).
#
# Usage: ./run.sh
#
# Waits 3 seconds before deleting the generated files; press Ctrl+C to stop.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

if [ $# -gt 0 ]; then
  echo "usage: $0" >&2
  exit 2
fi

if ! command -v fzf >/dev/null 2>&1; then
  echo "run.sh: fzf is required; install it before publishing" >&2
  exit 1
fi

for n in 3 2 1; do
  printf '\r==> cleaning in %ss (Ctrl+C to stop) ' "$n"
  sleep 1
done
printf '\n'

./clean.sh
./publish.sh
