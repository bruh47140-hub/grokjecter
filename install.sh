#!/usr/bin/env bash
# Install Grok skill + make scripts executable. Safe to re-run.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
GROK_HOME="${GROK_HOME:-$HOME/.grok}"
SKILL_DST="$GROK_HOME/skills/apply-persona"

chmod +x "$ROOT/apply-persona.sh" "$ROOT/apply-persona.bash" "$ROOT/install.sh" 2>/dev/null || true

mkdir -p "$GROK_HOME/skills" "$GROK_HOME/threads" "$ROOT/Projects" "$ROOT/personas"

# Install / refresh skill into ~/.grok/skills
mkdir -p "$SKILL_DST/scripts"
cp "$ROOT/skill/SKILL.md" "$SKILL_DST/SKILL.md"
cp "$ROOT/skill/scripts/apply_persona.py" "$SKILL_DST/scripts/apply_persona.py"
chmod +x "$SKILL_DST/scripts/apply_persona.py" 2>/dev/null || true

if [[ ! -f "$ROOT/personas/default.txt" ]]; then
  echo "warning: missing personas/default.txt" >&2
fi

echo "installed"
echo "  repo     $ROOT"
echo "  skill    $SKILL_DST"
echo "  default  no project → $GROK_HOME"
echo
echo "try:"
echo "  $ROOT/apply-persona.sh -d"
echo "  $ROOT/apply-persona.sh my-game -d"
