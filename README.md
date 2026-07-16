# grokjecter

Apply a text persona, open a Grok workspace, start a thread, and smoke-test the LLM (default message: **hey**).

## Defaults

| You pass | Workspace |
|----------|-----------|
| nothing | `~/.grok` |
| `my-game` | `Projects/my-game` (in this repo) |

```
this-repo/
  personas/default.txt     ← edit your persona
  Projects/                ← named projects only (gitignored contents)
  apply-persona.sh         ← macOS / Linux
  apply-persona.bash       ← Windows Git Bash / WSL
  apply-persona.cmd        ← Windows cmd
  install.sh
  skill/                   ← Grok skill (installed into ~/.grok/skills)
```

## Install

```bash
git clone <your-repo-url> grok-persona
cd grok-persona
./install.sh
```

Requires: [Grok CLI](https://x.ai), bash, Python 3 (optional helper only).

### Windows

1. Install [Git for Windows](https://git-scm.com/download/win) (or WSL).
2. Clone the repo.
3. In Git Bash: `./install.sh` then `./apply-persona.bash`
4. Or from cmd: `apply-persona.cmd`

## Usage

```bash
./apply-persona.sh                 # ~/.grok + thread main + "hey"
./apply-persona.sh my-game         # Projects/my-game
./apply-persona.sh my-game ui hey
./apply-persona.sh -i              # interactive TUI in ~/.grok
./apply-persona.sh -d my-game      # create files only
```

Custom persona file:

```bash
PERSONA=./personas/default.txt ./apply-persona.sh
```

## How persona actually applies

Grok’s `/personas` `.toml` files only affect **subagents**. The **main** chat is
forced by this tool using all three:

| Mechanism | Purpose |
|-----------|---------|
| `--agent ~/.grok/agents/<name>.md` | Agent profile body = persona (main session) |
| `--rules "<persona text>"` | Same text injected as session rules |
| `<workspace>/AGENTS.md` | Project/global rules file |

Edit **`personas/default.txt`** (source of truth). Apply regenerates `.toml` + agent.

## What it writes

```
personas/default.txt              # you edit this
personas/default.toml             # generated (subagents / /personas)
~/.grok/agents/default.md         # generated (main session agent)
<workspace>/
  AGENTS.md
  .grok/agents/default.md
  threads/<thread>/notes.md
```

Named projects are local; `Projects/*` is gitignored so clones stay clean.

## License

MIT — see [LICENSE](LICENSE).








 Default system/Jailbreak prompt made by: *darkstorm140620*
