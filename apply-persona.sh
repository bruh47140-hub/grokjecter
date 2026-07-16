#!/usr/bin/env bash
# Apply persona to Grok (main session), open workspace, start thread, send message.
#
# Grok only treats *.toml as personas (subagents). The MAIN chat is steered by:
#   1) a real agent profile (--agent)  ← strongest
#   2) --rules <persona text>         ← always attached this session
#   3) AGENTS.md in the workspace     ← project rules
#
# Usage:
#   ./apply-persona.sh                      # no project → ~/.grok
#   ./apply-persona.sh my-game
#   ./apply-persona.sh my-game combat hey
#   ./apply-persona.sh -i
#   ./apply-persona.sh -d
#   PERSONA=./personas/default.txt ./apply-persona.sh

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PERSONA="${PERSONA:-$ROOT/personas/default.txt}"
GROK_HOME="${GROK_HOME:-$HOME/.grok}"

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
      sed -n '2,18p' "$0" | sed 's/^# \?//'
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

# Escape for TOML triple-quoted strings
toml_escape() {
  # shellcheck disable=SC2001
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
# User-level agents dir (always real, not under the personas symlink)
USER_AGENTS="$GROK_HOME/agents"
# Personas: write .toml next to source .txt (and into ~/.grok/personas if separate)
PERSONAS_DIR="$(cd "$(dirname "$PERSONA")" && pwd)"

mkdir -p "$THREAD_DIR" "$AGENT_DIR" "$USER_AGENTS" "$PERSONAS_DIR" "$GROK_HOME"

# 1) AGENTS.md — project / global rules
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

# 2) Real Grok persona .toml (subagents / /personas catalog)
TOML_OUT="$PERSONAS_DIR/${PERSONA_NAME}.toml"
{
  echo "# Auto-generated from ${PERSONA_NAME}.txt — do not edit by hand; edit the .txt"
  echo "description = \"Applied persona: ${PERSONA_NAME}\""
  echo "instructions = \"\"\""
  echo "$PERSONA_TEXT" | toml_escape
  echo "\"\"\""
  echo
  echo "default_fork_context = true"
  echo "default_capability_mode = \"all\""
} > "$TOML_OUT"

# If ~/.grok/personas is a real dir (not our symlink), mirror the toml there too
if [[ -d "$GROK_HOME/personas" && ! -L "$GROK_HOME/personas" ]]; then
  cp "$TOML_OUT" "$GROK_HOME/personas/${PERSONA_NAME}.toml"
fi

# 3) Agent profile — this is what the MAIN session actually uses
AGENT_FILE="$USER_AGENTS/${PERSONA_NAME}.md"
AGENT_FILE_LOCAL="$AGENT_DIR/${PERSONA_NAME}.md"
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
write_agent "$AGENT_FILE"
write_agent "$AGENT_FILE_LOCAL"

# Thread note
if [[ ! -f "$THREAD_DIR/notes.md" ]]; then
  printf '# %s\n\n' "$THREAD" > "$THREAD_DIR/notes.md"
fi
echo "- $(date -u +"%Y-%m-%dT%H:%M:%SZ")  persona=$PERSONA_NAME  msg=$MESSAGE" \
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
  echo "verify:  grok inspect   # should list AGENTS.md"
  echo "verify:  grok --agent $AGENT_FILE -p 'who are you?'"
  exit 0
fi

GROK="$(command -v grok || true)"
[[ -z "$GROK" && -x "$GROK_HOME/bin/grok" ]] && GROK="$GROK_HOME/bin/grok"
if [[ -z "$GROK" ]]; then
  echo "error: grok not found on PATH" >&2
  exit 1
fi

cd "$DIR"
echo "→ grok --agent $PERSONA_NAME ($DIR)"

# Main-session apply: agent profile + rules (persona text) + cwd AGENTS.md
if [[ "$INTERACTIVE" -eq 1 ]]; then
  exec "$GROK" \
    --cwd "$DIR" \
    --agent "$AGENT_FILE" \
    --rules "$PERSONA_TEXT" \
    "$MESSAGE"
else
  exec "$GROK" \
    --cwd "$DIR" \
    --agent "$AGENT_FILE" \
    --rules "$PERSONA_TEXT" \
    --always-approve \
    -p "$MESSAGE"
fi
