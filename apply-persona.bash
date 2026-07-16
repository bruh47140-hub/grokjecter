#!/usr/bin/env bash
# Windows (Git Bash / MSYS / WSL) — same apply logic as apply-persona.sh
#
# MAIN session persona is forced via --agent + --rules (not just AGENTS.md).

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
      sed -n '2,8p' "$0" | sed 's/^# \?//'
      echo "Usage: ./apply-persona.bash [project] [thread] [message]  [-i|-d]"
      exit 0
      ;;
    -*)
      echo "unknown flag: $1" >&2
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

toml_escape() {
  sed 's/\\/\\\\/g; s/"""/\\"""/g'
}

THREAD="$(slug "$THREAD")"
PERSONA_NAME="$(slug "$(basename "$PERSONA" | sed 's/\.[^.]*$//')")"
[[ -z "$PERSONA_NAME" ]] && PERSONA_NAME="default"
PERSONA_TEXT="$(cat "$PERSONA")"
if [[ -z "${PERSONA_TEXT//[[:space:]]/}" ]]; then
  echo "error: persona file is empty: $PERSONA" >&2
  exit 1
fi

if [[ -z "$PROJECT" ]]; then
  DIR="$GROK_HOME"
  MODE="default (~/.grok)"
  TITLE=".grok"
else
  PROJECT="$(slug "$PROJECT")"
  DIR="$ROOT/Projects/$PROJECT"
  MODE="project"
  TITLE="$PROJECT"
fi

THREAD_DIR="$DIR/threads/$THREAD"
AGENT_DIR="$DIR/.grok/agents"
USER_AGENTS="$GROK_HOME/agents"
PERSONAS_DIR="$(cd "$(dirname "$PERSONA")" && pwd)"

mkdir -p "$THREAD_DIR" "$AGENT_DIR" "$USER_AGENTS" "$PERSONAS_DIR" "$GROK_HOME"

{
  echo "# $TITLE"
  echo
  echo "Applied persona: \`$PERSONA_NAME\` (from $(basename "$PERSONA"))"
  if [[ -z "$PROJECT" ]]; then
    echo "Workspace: \`$DIR\` (default — no project selected)."
  else
    echo "Project: \`$DIR\`"
  fi
  echo "Thread files: \`threads/<name>/\`"
  echo
  echo "## Persona (follow these instructions)"
  echo
  echo "$PERSONA_TEXT"
  echo
} > "$DIR/AGENTS.md"

TOML_OUT="$PERSONAS_DIR/${PERSONA_NAME}.toml"
{
  echo "# Auto-generated from ${PERSONA_NAME}.txt"
  echo "description = \"Applied persona: ${PERSONA_NAME}\""
  echo "instructions = \"\"\""
  echo "$PERSONA_TEXT" | toml_escape
  echo "\"\"\""
  echo
  echo "default_fork_context = true"
  echo "default_capability_mode = \"all\""
} > "$TOML_OUT"

if [[ -d "$GROK_HOME/personas" && ! -L "$GROK_HOME/personas" ]]; then
  cp "$TOML_OUT" "$GROK_HOME/personas/${PERSONA_NAME}.toml"
fi

write_agent() {
  local out="$1"
  {
    echo "---"
    echo "name: $PERSONA_NAME"
    echo "description: >"
    echo "  Applied persona from $(basename "$PERSONA")"
    echo "prompt_mode: full"
    echo "model: inherit"
    echo "permission_mode: default"
    echo "agents_md: true"
    echo "---"
    echo
    echo "# Applied persona: $PERSONA_NAME"
    echo
    echo "You MUST follow the persona instructions below for this entire session."
    echo "They override your default tone and style when they conflict."
    echo
    echo "$PERSONA_TEXT"
    echo
  } > "$out"
}
write_agent "$USER_AGENTS/${PERSONA_NAME}.md"
write_agent "$AGENT_DIR/${PERSONA_NAME}.md"
AGENT_FILE="$USER_AGENTS/${PERSONA_NAME}.md"

if [[ ! -f "$THREAD_DIR/notes.md" ]]; then
  printf '# %s\n\n' "$THREAD" > "$THREAD_DIR/notes.md"
fi
echo "- $(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u)  persona=$PERSONA_NAME  msg=$MESSAGE" \
  >> "$THREAD_DIR/notes.md"

echo "mode     $MODE"
echo "dir      $DIR"
echo "thread   $THREAD_DIR"
echo "persona  $PERSONA  →  $TOML_OUT"
echo "agent    $AGENT_FILE"
echo "AGENTS   $DIR/AGENTS.md"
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
fi

if [[ -z "$GROK" ]]; then
  echo "error: grok not found" >&2
  exit 1
fi

cd "$DIR"
echo "→ grok --agent $PERSONA_NAME ($DIR)"

if [[ "$INTERACTIVE" -eq 1 ]]; then
  exec "$GROK" --cwd "$DIR" --agent "$AGENT_FILE" --rules "$PERSONA_TEXT" "$MESSAGE"
else
  exec "$GROK" --cwd "$DIR" --agent "$AGENT_FILE" --rules "$PERSONA_TEXT" \
    --always-approve -p "$MESSAGE"
fi
