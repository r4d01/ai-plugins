#!/usr/bin/env bash
# Build from local sources and pinned models; no network, versioning or commits.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
if [ $# -gt 0 ]; then
  echo "usage: $0" >&2
  exit 2
fi

run_scripts() {
  local script ran=0
  for script in build/[0-9][0-9]-*; do
    case "$script" in
      *.py) echo "==> $script"; python3 -I -B "$script" ;;
      *.sh) echo "==> $script"; bash "$script" ;;
      *)    continue ;;
    esac
    ran=$((ran + 1))
  done
  if [ "$ran" -eq 0 ]; then
    echo "generate.sh: no scripts found in build/" >&2
    exit 1
  fi
}

run_scripts
