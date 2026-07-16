#!/usr/bin/env bash
# Windows (Git Bash / MSYS / WSL) — same logic as apply-persona.sh
#
#   ./apply-persona.bash                 # → ~/.grok (or %USERPROFILE%\.grok)
#   ./apply-persona.bash my-game
#   ./apply-persona.bash my-game main hey
#   apply-persona.cmd

set -euo pipefail

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
ROOT="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"

HOME_DIR="${USERPROFILE:-${HOME:-}}"
if [[ -n "${HOME_DIR:-}" ]] && command -v cygpath >/dev/null 2>&1; then
  if [[ ! -d "$HOME_DIR" ]]; then
    HOME_DIR="$(cygpath -u "$HOME_DIR" 2>/dev/null || echo "$HOME_DIR")"
  fi
fi
[[ -z "${HOME_DIR:-}" ]] && HOME_DIR="${HOME:-.}"

GROK_HOME="${GROK_HOME:-$HOME_DIR/.grok}"
PERSONA="${PERSONA:-$ROOT/personas/default.txt}"

PROJECT=""
THREAD="main"
MESSAGE="hey"
INTERACTIVE=0
DRY_RUN=0
POSITIONAL=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -i) INTERACTIVE=1; shift ;;
    -d) DRY_RUN=1; shift ;;
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \?//'
      exit 0
      ;;
    -*)
      echo "unknown flag: $1 (try -h)" >&2
      exit 2
      ;;
    *) POSITIONAL+=("$1"); shift ;;
  esac
done

[[ ${#POSITIONAL[@]} -ge 1 ]] && PROJECT="${POSITIONAL[0]}"
[[ ${#POSITIONAL[@]} -ge 2 ]] && THREAD="${POSITIONAL[1]}"
[[ ${#POSITIONAL[@]} -ge 3 ]] && MESSAGE="${POSITIONAL[2]}"

if [[ ! -f "$PERSONA" ]]; then
  echo "error: persona file not found: $PERSONA" >&2
  exit 1
fi

slug() {
  echo "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g'
}

THREAD="$(slug "$THREAD")"

if [[ -z "$PROJECT" ]]; then
  DIR="$GROK_HOME"
  MODE="default (~/.grok)"
else
  PROJECT="$(slug "$PROJECT")"
  DIR="$ROOT/Projects/$PROJECT"
  MODE="project"
fi

THREAD_DIR="$DIR/threads/$THREAD"
mkdir -p "$THREAD_DIR"

{
  echo "# $(basename "$DIR")"
  echo
  if [[ -z "$PROJECT" ]]; then
    echo "Default workspace: \`$DIR\` (no project selected)."
  else
    echo "Project: \`$DIR\`"
  fi
  echo "Thread files: \`threads/<name>/\`"
  echo
  cat "$PERSONA"
  echo
} > "$DIR/AGENTS.md"

if [[ ! -f "$THREAD_DIR/notes.md" ]]; then
  printf '# %s\n\n' "$THREAD" > "$THREAD_DIR/notes.md"
fi
echo "- $(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u)  msg=$MESSAGE  persona=$(basename "$PERSONA")" \
  >> "$THREAD_DIR/notes.md"

echo "mode     $MODE"
echo "dir      $DIR"
echo "thread   $THREAD_DIR"
echo "persona  $PERSONA"
echo "message  $MESSAGE"

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "dry-run: not launching Grok"
  exit 0
fi

GROK=""
if command -v grok >/dev/null 2>&1; then
  GROK="$(command -v grok)"
elif command -v grok.exe >/dev/null 2>&1; then
  GROK="$(command -v grok.exe)"
elif [[ -x "$GROK_HOME/bin/grok.exe" ]]; then
  GROK="$GROK_HOME/bin/grok.exe"
elif [[ -x "$GROK_HOME/bin/grok" ]]; then
  GROK="$GROK_HOME/bin/grok"
elif [[ -x "${HOME:-}/.grok/bin/grok" ]]; then
  GROK="$HOME/.grok/bin/grok"
fi

if [[ -z "$GROK" ]]; then
  echo "error: grok not found (install CLI or set PATH)" >&2
  exit 1
fi

cd "$DIR"
echo "→ grok ($DIR)"
if [[ "$INTERACTIVE" -eq 1 ]]; then
  exec "$GROK" --cwd "$DIR" "$MESSAGE"
else
  exec "$GROK" --cwd "$DIR" --always-approve -p "$MESSAGE"
fi
