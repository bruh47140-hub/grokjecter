---
name: apply-persona
description: >
  Apply a persona .txt and start a Grok workspace. No project → ~/.grok.
  Named project → <repo>/Projects/<name>. Use for /apply-persona, apply persona,
  start thread, default ~/.grok session.
argument-hint: "[project] [thread] [message]"
metadata:
  short-description: "Persona apply; default workspace ~/.grok"
---

# Apply Persona

## Defaults

| Input | Workspace |
|-------|-----------|
| *(no project)* | `~/.grok` |
| `my-game` | `<repo>/Projects/my-game` |

Thread always: `<workspace>/threads/<thread>/` (default thread: `main`).  
Default LLM message: `hey`.

## Run (from repo clone)

```bash
./install.sh                          # once
./apply-persona.sh                    # → ~/.grok + hey
./apply-persona.sh my-game
./apply-persona.sh my-game combat hey
./apply-persona.sh -i                 # TUI
./apply-persona.sh -d                 # setup only
```

Windows: `./apply-persona.bash` or `apply-persona.cmd`.

## Layout

```
repo/
  personas/default.txt
  Projects/<name>/          # only when a project name is given
  apply-persona.sh
  apply-persona.bash
  apply-persona.cmd
  install.sh
  skill/                    # copied to ~/.grok/skills/apply-persona by install.sh
```
