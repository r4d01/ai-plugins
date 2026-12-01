#!/usr/bin/env bash
# Tag the current main with the version publish.sh set in plugins.json (vX.Y.Z). Never pushes.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

if [ $# -gt 0 ]; then
  echo "usage: $0" >&2
  exit 2
fi
fail() { echo "tag-release.sh: $*" >&2; exit 1; }

[ "$(git branch --show-current)" = main ] || fail "check out main first"
[ -z "$(git status --porcelain)" ] || fail "main has uncommitted changes"

# Tag only what is on the remote main, so the tag marks a published release.
if git remote get-url origin >/dev/null 2>&1; then
  git fetch --quiet origin
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] \
    || fail "main differs from origin/main; pull or push first"
fi

version=$(sed -nE 's/^[[:space:]]*"version":[[:space:]]*"([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' plugins.json \
  | head -n1)
[ -n "$version" ] || fail "plugins.json has no \"version\": \"<major>.<minor>.<patch>\""
tag="v$version"

if old=$(git rev-parse -q --verify "refs/tags/$tag^{commit}"); then
  [ "$old" = "$(git rev-parse HEAD)" ] || fail "tag $tag already marks $(git rev-parse --short "$old")"
  echo "==> $tag already marks main"
else
  git tag --annotate "$tag" --message "$tag"
  echo "==> tagged $tag on $(git rev-parse --short HEAD)"
fi
echo "==> push it: git push origin $tag"
