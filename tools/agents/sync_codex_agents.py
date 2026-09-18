"""Regenerate .codex/agents/*.toml from .claude/agents/*.md.

The two tools run the same crew against the same repo, so their role
definitions have to say the same thing. They drifted once already: a Claude-side
edit landed and the Codex copy kept the old text, which is the quiet kind of
rot — nothing errors, one of the two agents is just working from a stale brief.

The Claude `.md` files are the source. This script strips their YAML
frontmatter, rewrites the handful of names that genuinely differ between the
two environments, and writes the TOML copies. Run it after editing any agent:

    python tools/agents/sync_codex_agents.py

`tools`/`model` from the frontmatter are deliberately not carried over: Codex
decides an agent's tool access and model its own way, and inventing TOML keys
it does not read would be noise.
"""

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / ".claude/agents"
TARGET_DIR = ROOT / ".codex/agents"

# The product spec lives in different files for the two tools: Claude reads
# CLAUDE.md at the repo root, while Codex's AGENTS.md was reduced to pointers
# and the numbered spec moved to docs/urun-gereksinimleri.md.
SUBSTITUTIONS = [
    ("`CLAUDE.md`", "`docs/urun-gereksinimleri.md`"),
    ("CLAUDE.md", "docs/urun-gereksinimleri.md"),
    (".claude/skills/", ".Codex/skills/"),
    (".claude/agents/", ".Codex/agents/"),
    ("main Claude", "main Codex"),
    ("Claude Code", "Codex"),
]

FRONTMATTER = re.compile(r"\A---\n(?P<meta>.*?)\n---\n(?P<body>.*)\Z", re.DOTALL)


def parse(text):
    """Split an agent file into its frontmatter fields and its body."""
    match = FRONTMATTER.match(text)
    if match is None:
        raise ValueError("no YAML frontmatter")
    meta = {}
    key = None
    for line in match.group("meta").splitlines():
        if line.startswith(" ") and key:  # folded continuation line
            meta[key] += " " + line.strip()
            continue
        key, _, value = line.partition(":")
        key = key.strip()
        meta[key] = value.strip()
    if "name" not in meta or "description" not in meta:
        raise ValueError("frontmatter needs both name and description")
    return meta, match.group("body").strip()


def convert(text):
    for claude, codex in SUBSTITUTIONS:
        text = text.replace(claude, codex)
    return text


def quote(value):
    """A TOML basic string. Descriptions carry quotes and backslashes."""
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    sources = sorted(SOURCE_DIR.glob("*.md"))
    if not sources:
        raise SystemExit(f"no agent definitions under {SOURCE_DIR}")

    TARGET_DIR.mkdir(parents=True, exist_ok=True)
    written = []
    for source in sources:
        meta, body = parse(source.read_text(encoding="utf-8"))
        name = meta["name"]
        if body.count('"""'):
            raise SystemExit(f"{source.name}: body contains \"\"\", which would "
                             "close the TOML multi-line string early")
        document = (
            f"# Generated from .claude/agents/{source.name} by "
            "tools/agents/sync_codex_agents.py — edit that file, not this one.\n"
            f"name = {quote(name)}\n"
            f"description = {quote(convert(meta['description']))}\n"
            f'developer_instructions = """\n{convert(body)}"""\n'
        )
        target = TARGET_DIR / f"{name}.toml"
        target.write_text(document, encoding="utf-8", newline="\n")
        written.append(target.name)

    stale = {p.name for p in TARGET_DIR.glob("*.toml")} - set(written)
    for name in sorted(stale):
        print(f"stale (no longer has a .claude/agents source): {name}")

    print(f"synced {len(written)} agents: {', '.join(written)}")
    sync_dispatch_skill()


# The dispatching skill is the one skill whose two copies genuinely differ
# (paths and the spec's filename), so it is the one that drifts. Every other
# skill under .agents/skills is a plain copy and is left alone.
DISPATCH_SKILL = "skills/dispatching-citymate-agents/SKILL.md"


def sync_dispatch_skill():
    source = ROOT / ".claude" / DISPATCH_SKILL
    target = ROOT / ".agents" / DISPATCH_SKILL
    if not source.exists():
        print(f"skipped skill sync: {source} is missing")
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(convert(source.read_text(encoding="utf-8")), encoding="utf-8",
                      newline="\n")
    print(f"synced skill: {DISPATCH_SKILL}")


if __name__ == "__main__":
    main()
