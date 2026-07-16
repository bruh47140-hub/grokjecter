#!/usr/bin/env python3
"""Optional helper. Prefer apply-persona.sh / .bash.

No project → ~/.grok
Named project → <repo>/Projects/<name>
"""

from __future__ import annotations

import argparse
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

# repo root = skill/scripts/../../
REPO = Path(__file__).resolve().parents[2]
GROK_HOME = Path.home() / ".grok"
DEFAULT_PERSONA = REPO / "personas" / "default.txt"


def slug(s: str) -> str:
    s = s.strip().lower()
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    return s[:64] or "main"


def apply(project: str | None, thread: str, persona_file: Path) -> Path:
    thread = slug(thread)
    if not persona_file.is_file():
        raise SystemExit(f"error: persona not found: {persona_file}")

    body = persona_file.read_text(encoding="utf-8").strip()

    if not project:
        pdir = GROK_HOME
        title = ".grok"
        header = f"Default workspace: `{pdir}` (no project selected)."
    else:
        project = slug(project)
        pdir = REPO / "Projects" / project
        title = project
        header = f"Project: `{pdir}`"

    tdir = pdir / "threads" / thread
    tdir.mkdir(parents=True, exist_ok=True)

    (pdir / "AGENTS.md").write_text(
        f"# {title}\n\n{header}\nThread files: `threads/<name>/`\n\n{body}\n",
        encoding="utf-8",
    )

    notes = tdir / "notes.md"
    if not notes.exists():
        notes.write_text(f"# {thread}\n\n", encoding="utf-8")
    with notes.open("a", encoding="utf-8") as f:
        f.write(f"- {datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}  applied\n")

    print(f"dir      {pdir}")
    print(f"thread   {tdir}")
    print(f"persona  {persona_file}")
    return pdir


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("project", nargs="?", default=None, help="omit for ~/.grok")
    ap.add_argument("thread", nargs="?", default="main")
    ap.add_argument("-p", "--persona", default=str(DEFAULT_PERSONA))
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args()

    if args.list:
        proj = REPO / "Projects"
        print("(default) ~/.grok")
        if proj.is_dir():
            for p in sorted(proj.iterdir()):
                if p.is_dir() and p.name != ".git":
                    print(p.name)
        return 0

    apply(args.project, args.thread, Path(args.persona).expanduser())
    return 0


if __name__ == "__main__":
    sys.exit(main())
