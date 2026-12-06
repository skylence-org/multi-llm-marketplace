#!/usr/bin/env python3
"""Keep the AGENTS.md guideline templates in step with XVE starter's rule files.

One source for the guideline text: XVE-BV/claude-marketplace,
plugins/starter/skills/setup/assets/rules/starter-{advisor,chat,coding,writing}.md.
Each core-<cli> template is those four files inside the core:guidelines fence,
with the herdr agent-org advisor sentence, plus the per-CLI edits in CLIS below.

  python3 tools/sync-agents-md.py           check every template, exit 1 on drift
  python3 tools/sync-agents-md.py --write   regenerate them

STARTER_RULES=<dir> reads the rule files from a local checkout instead of
GitHub (main).
"""
import os
import sys
import urllib.request

RAW = "https://raw.githubusercontent.com/XVE-BV/claude-marketplace/main/plugins/starter/skills/setup/assets/rules/"
FILES = ["starter-advisor.md", "starter-chat.md", "starter-coding.md", "starter-writing.md"]
ANCHOR = "Without an advisor() tool, run the same checkpoints as explicit self-review."
HERDR = (
    "In a herdr agent-org session the ORG is the advisor: route approach checks to your "
    "orchestrator through the board todo (a [BLOCKER] comment) plus relay_send, and never "
    "burn turns hunting for an advisor tool. With neither, run the same checkpoints as "
    "explicit self-review."
)
GROK_EFFORT = (
    "Grok effort when spawning workers or subagents (spawn_subagent, a dispatch script, or "
    "`grok --effort`): default medium \u2014 never high/max by habit. Raise to high only when YOU "
    "judge the lane complex (multi-file design choice, ambiguous acceptance, cross-repo blast "
    "radius, or a prior bounce for wrong approach) and note the reason; mechanical edits, "
    "single-surface fixes, and copy-paste-exact briefs stay medium."
)
# template path -> (lines inserted before the chat rule, text replacements in the chat rule)
CLIS = {
    "plugins/core-codex/templates/agents-md.md": ([], []),
    "plugins/core-antigravity/templates/agents-md.md": ([], []),
    "plugins/core-grok/templates/agents-md.md": (
        [GROK_EFFORT],
        [("use the structured questions tool", "use the structured `ask_user_question` tool")],
    ),
}


def rule(name):
    local = os.environ.get("STARTER_RULES")
    if local:
        with open(os.path.join(local, name), encoding="utf-8") as f:
            return f.read()
    with urllib.request.urlopen(RAW + name, timeout=30) as r:
        return r.read().decode("utf-8")


def build(rules, extra, subs):
    advisor, chat, coding, writing = rules
    if advisor.count(ANCHOR) != 1:
        sys.exit("sync-agents-md: starter-advisor.md no longer holds the anchor sentence; update ANCHOR here")
    advisor = advisor.replace(ANCHOR, HERDR)
    for a, b in subs:
        if chat.count(a) != 1:
            sys.exit(f"sync-agents-md: starter-chat.md no longer holds {a!r}; update CLIS here")
        chat = chat.replace(a, b)
    parts = [advisor] + extra + [chat, coding, writing]
    return "<!-- BEGIN core:guidelines -->\n" + "\n".join(parts) + "\n<!-- END core:guidelines -->\n"


def main():
    rules = [rule(n).replace("\r\n", "\n").strip("\n") for n in FILES]
    write = "--write" in sys.argv[1:]
    drift = []
    for path, (extra, subs) in CLIS.items():
        want = build(rules, extra, subs)
        if write:
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(want)
            print(f"wrote {path}")
            continue
        with open(path, encoding="utf-8") as f:
            if f.read() != want:
                drift.append(path)
    if drift:
        sys.exit("AGENTS.md drift from XVE starter's rule files: " + ", ".join(drift)
                 + "; run python3 tools/sync-agents-md.py --write")
    if not write:
        print("AGENTS.md templates: in sync with XVE starter")


main()
