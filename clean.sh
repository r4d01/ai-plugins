#!/usr/bin/env bash
# Delete everything generate.sh generates: the plugins and the marketplace files.
#
# Usage: ./clean.sh
#
# Removes claude/, codex/, .claude-plugin/ and .agents. Sources (plugins/, build/) are
# never touched. Run ./generate.sh (or ./run.sh) to rebuild them.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

generated=(claude codex .claude-plugin .agents)

removed=0
for path in "${generated[@]}"; do
  if [ -e "$path" ]; then
    rm -rf -- "$path"
    echo "==> removed $path"
    removed=$((removed + 1))
  fi
done
[ "$removed" -gt 0 ] || echo "==> nothing to clean"
