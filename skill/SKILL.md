---
name: apply-persona
description: >
  Apply a persona .txt into Grok's main session (agent profile + --rules +
  AGENTS.md). No project → ~/.grok. Named project → Projects/<name>. Use for
  /apply-persona, apply persona, persona not working, start thread.
argument-hint: "[project] [thread] [message]"
metadata:
  short-description: "Force persona on main Grok session"
---

# Apply Persona

## Why AGENTS.md alone felt broken

Grok **personas** (`.toml` under `~/.grok/personas`) only style **subagents**.
The main chat needs an **agent profile** and/or **`--rules`**.

`apply-persona.sh` does all of:

1. Writes agent → `~/.grok/agents/<name>.md` and launches with `--agent`
2. Passes `--rules` with the persona text
3. Writes `<workspace>/AGENTS.md`
4. Writes `personas/<name>.toml` for subagents / `/personas`

## Defaults

| Input | Workspace |
|-------|-----------|
| *(none)* | `~/.grok` |
| `my-game` | `<repo>/Projects/my-game` |

## Run

```bash
./install.sh
./apply-persona.sh                 # ~/.grok + hey
./apply-persona.sh my-game
# confirm:
./apply-persona.sh -d
grok --agent ~/.grok/agents/default.md -p "who are you? confirm persona"
```

Edit source: `personas/default.txt` only.