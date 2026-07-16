#!/usr/bin/env bash
# Apply persona, open a workspace, start a thread, message Grok (default: hey).
#
# Usage:
#   ./apply-persona.sh                      # no project → ~/.grok
#   ./apply-persona.sh my-game              # → <repo>/Projects/my-game
#   ./apply-persona.sh my-game combat hey
#   ./apply-persona.sh -i                   # interactive TUI in ~/.grok
#   ./apply-persona.sh -d my-game           # setup only
#   PERSONA=./personas/default.txt ./apply-persona.sh

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PERSONA="${PERSONA:-$ROOT/personas/default.txt}"
GROK_HOME="${GROK_HOME:-$HOME/.grok}"

PROJECT=""          # empty = default ~/.grok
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
      sed -n '2,14p' "$0" | sed 's/^# \?//'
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
  # No project selected → default workspace is ~/.grok
  DIR="$GROK_HOME"
  MODE="default (~/.grok)"
else
  PROJECT="$(slug "$PROJECT")"
  DIR="$ROOT/Projects/$PROJECT"
  MODE="project"
fi

THREAD_DIR="$DIR/threads/$THREAD"
mkdir -p "$THREAD_DIR"

# System rules for this workspace (Grok loads AGENTS.md from cwd tree)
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
echo "- $(date -u +"%Y-%m-%dT%H:%M:%SZ")  msg=$MESSAGE  persona=$(basename "$PERSONA")" \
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

GROK="$(command -v grok || true)"
[[ -z "$GROK" && -x "$GROK_HOME/bin/grok" ]] && GROK="$GROK_HOME/bin/grok"
if [[ -z "$GROK" ]]; then
  echo "error: grok not found on PATH" >&2
  exit 1
fi

cd "$DIR"
echo "→ grok ($DIR)"
if [[ "$INTERACTIVE" -eq 1 ]]; then
  exec "$GROK" --cwd "$DIR" "$MESSAGE"
else
  exec "$GROK" --cwd "$DIR" --always-approve -p "$MESSAGE"
fi
