#!/usr/bin/env bash
# Prepare a release and offer a selected-file local commit. Never pushes.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
generated=(claude codex .claude-plugin .agents)

# ---- git helpers --------------------------------------------------------------

in_git() { git rev-parse --git-dir >/dev/null 2>&1; }

# The remote default branch, e.g. origin/main; empty if there is none.
base_ref() {
  if git rev-parse --verify -q refs/remotes/origin/HEAD >/dev/null; then
    git rev-parse --abbrev-ref origin/HEAD
    return
  fi
  local b
  for b in main master; do
    if git rev-parse --verify -q "refs/remotes/origin/$b" >/dev/null; then
      echo "origin/$b"
      return
    fi
  done
}

# "version" from a plugins.json on stdin.
read_version() { sed -nE 's/^[[:space:]]*"version":[[:space:]]*"([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' | head -n1; }

# ---- 1. version -----------------------------------------------------------------

bump_version() {
  local base="$1" remote="" new
  new=$(read_version < plugins.json)
  if [ -z "$new" ]; then
    echo "publish.sh: plugins.json needs a \"version\": \"<major>.<minor>.<patch>\"" >&2
    exit 1
  fi
  if [ -n "$base" ]; then
    remote=$(git show "$base:plugins.json" 2>/dev/null | read_version) || remote=""
  fi
  if [ -n "$remote" ]; then
    new="${remote%.*}.$(( ${remote##*.} + 1 ))"
    sed -i -E "s/^([[:space:]]*\"version\":[[:space:]]*\")[0-9]+\.[0-9]+\.[0-9]+\"/\1$new\"/" plugins.json
    echo "==> version: $remote on $base -> $new"
  else
    echo "==> version: none on the remote branch, keeping $new"
  fi
}

# ---- 3. commit ------------------------------------------------------------------

commit_message() {
  local diff prompt out tmp baseline path choice line
  # Describe this commit's selected sources, never generated output or earlier commits.
  local paths=()
  for path in "${selected[@]}"; do paths+=(":(literal)$path"); done
  for path in "${generated[@]}"; do paths+=(":(exclude,literal)$path"); done
  if git rev-parse --verify -q HEAD >/dev/null; then
    baseline=HEAD
  else
    baseline=$(git hash-object -t tree /dev/null)
  fi
  diff=$(git diff --cached "$baseline" -- "${paths[@]}" \
           | python3 -c 'import sys; print(sys.stdin.read()[:100000], end="")')
  prompt="Write a git commit message for the diff below. First line: an imperative summary \
of at most 60 characters, no trailing period. Then, only if it helps, a blank line and up \
to three short '- ' bullets. Don't mention the plugin version change: it is added \
separately. Output only the message: no code fences, no preamble."

  while true; do
    if ! choice=$(printf '%s\n' 'Generate with Claude' 'Generate with Codex' 'Enter manually' \
        | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= fzf --no-multi --height=8 --layout=reverse \
            --prompt='Commit message > ' --header='Choose a message source | Esc: cancel'); then
      return 1
    fi
    out=""
    case "$choice" in
      'Generate with Claude')
        if ! command -v claude >/dev/null 2>&1; then
          echo "Claude is not installed; choose another option." >&2
          continue
        fi
        echo "==> generating with Claude" >&2
        if ! out=$(printf '%s\n' "$diff" \
            | claude -p --model "${CLAUDE_COMMIT_MODEL:-haiku}" "$prompt"); then
          echo "Claude failed; choose again." >&2
          continue
        fi ;;
      'Generate with Codex')
        if ! command -v codex >/dev/null 2>&1; then
          echo "Codex is not installed; choose another option." >&2
          continue
        fi
        echo "==> generating with Codex" >&2
        tmp=$(mktemp) || return 1
        if ! printf '%s\n\n%s\n' "$prompt" "$diff" \
            | codex exec --model "${CODEX_COMMIT_MODEL:-gpt-6-luna}" --sandbox read-only \
                --skip-git-repo-check --output-last-message "$tmp" - >/dev/null; then
          rm -f -- "$tmp"
          echo "Codex failed; choose again." >&2
          continue
        fi
        out=$(cat "$tmp"); rm -f -- "$tmp" ;;
      'Enter manually')
        echo "Enter the message without the version prefix; finish with a line containing only '.'." >&2
        while true; do
          IFS= read -r line || return 1
          [ "$line" != . ] || break
          out+="$line"$'\n'
        done ;;
      *) return 1 ;;
    esac
    # Remove generator code fences and surrounding whitespace; preserve manual text.
    if [ "$choice" != 'Enter manually' ]; then
      out=$(printf '%s\n' "$out" | { grep -v '^```' || true; })
    fi
    out=$(printf '%s' "$out" | python3 -c 'import sys; print(sys.stdin.read().strip(), end="")')
    if [ -z "$out" ]; then
      echo "The message is empty; choose again." >&2
      continue
    fi
    printf '%s\n' "$out"
    return
  done
}

offer_commit() {
  local version answer msg selection_file status
  local -a files=() selected=()
  # Disable rename detection: both old and new paths can be selected explicitly.
  mapfile -d '' -t files < <(
    { git diff --name-only --no-renames -z
      git diff --cached --name-only --no-renames -z
      git ls-files --others --exclude-standard -z
    } | sort -zu
  )
  if [ ${#files[@]} -eq 0 ]; then
    echo "==> no changes"
    return
  fi
  if [ ! -t 0 ]; then
    echo "==> not a terminal, not staging or committing"
    return
  fi
  selection_file=$(mktemp)
  # NUL-delimited paths preserve spaces, newlines, and wildcard characters.
  # Clear user defaults so they cannot change the selection/output contract.
  if printf '%s\0' "${files[@]}" | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= fzf \
      --multi --read0 --print0 --sync --layout=reverse \
      --marker='★' --color='marker:yellow' \
      --prompt='Files to commit > ' \
      --header='Tab: toggle | Ctrl-A: all | Ctrl-D: none | Enter: confirm | Esc: cancel' \
      --bind='start:select-all,ctrl-a:select-all,ctrl-d:deselect-all' \
      --bind='enter:transform:if [ "$FZF_SELECT_COUNT" -gt 0 ]; then echo accept; else echo abort; fi' \
      > "$selection_file"; then
    mapfile -d '' -t selected < "$selection_file"
    rm -f -- "$selection_file"
  else
    status=$?
    rm -f -- "$selection_file"
    if [ "$status" -eq 1 ] || [ "$status" -eq 130 ]; then
      echo "==> selection cancelled, nothing staged or committed"
      return
    fi
    echo "publish.sh: file selector failed (exit $status); nothing staged or committed" >&2
    return "$status"
  fi
  if [ ${#selected[@]} -eq 0 ]; then
    echo "==> no files selected, nothing staged or committed"
    return
  fi
  printf '==> Selected files:\n'
  printf '  %q\n' "${selected[@]}"
  read -r -p "Stage these files and create a new commit? [y/N] " answer || return 0
  case "$answer" in y|Y|yes) ;; *) echo "==> not committing"; return ;; esac

  git --literal-pathspecs add -A -- "${selected[@]}"
  version=v$(read_version < plugins.json)
  echo "==> writing the commit message"
  if ! msg=$(commit_message); then
    echo "==> message selection cancelled; selected files remain staged, no commit created"
    return
  fi
  # --only keeps pre-existing staged changes to unselected files out of this commit.
  git --literal-pathspecs commit --quiet --only -m "$version: $msg" -- "${selected[@]}"
  git log -1 --format='==> committed %h%n%n%B'
}

if [ $# -gt 0 ]; then
  echo "usage: $0" >&2
  exit 2
fi
if ! command -v fzf >/dev/null 2>&1; then
  echo "publish.sh: fzf is required; install it before publishing" >&2
  exit 1
fi
base=""
if in_git; then
  if git remote get-url origin >/dev/null 2>&1; then
    # Do not derive a release version from stale remote history.
    git fetch --quiet origin
    base=$(base_ref)
  fi
fi
bump_version "$base"
./generate.sh
if in_git; then
  offer_commit
fi
