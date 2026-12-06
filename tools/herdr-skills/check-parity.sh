#!/bin/sh
# check-parity: drift check for the herdr-agent-org claude/grok skill pairs.
#
# Unlike the soloterm role skills (one canonical source, byte-identical
# copies), the two herdr variants are DELIBERATE voice forks: claude carries
# the full prose, grok the condensed form. A byte diff would always fail, so
# this checks the two things that must never diverge:
#   1. the LAW set in the orchestrators (same L-numbers, same titles), and
#   2. load-bearing invariant phrases per skill pair, present in BOTH files.
# The failure class this catches is one variant updated and its sibling
# forgotten, which is how marketplace#37's read-source contradiction happened.
#
# Adding doctrine? If a clause is load-bearing across variants, add its
# marker phrase to the `both` lines below in the same PR.
set -u

cd "$(dirname "$0")/../.." || exit 1
# The claude member (herdr-agent-org) lives in skylence-org/rust-binary-org-relay:
# plugin/ is the Claude plugin, skills/ the role skills its binary serves over
# MCP (dirs named after the frontmatter name). CI checks out the release
# herdr-plugins/org-relay/relay-ctl pins; locally pass ORG_RELAY_SRC=<checkout>.
RS=${ORG_RELAY_SRC:?set ORG_RELAY_SRC to a rust-binary-org-relay checkout}
C=$RS/plugin
csk() { case $1 in orchestrator|replacer|org-audit|fleet) echo "$RS/skills/herdr-$1/SKILL.md" ;; herdr) echo "$RS/skills/herdr-control/SKILL.md" ;; herdr-setup) echo "$C/skills/herdr-setup/SKILL.md" ;; *) echo "$RS/skills/$1/SKILL.md" ;; esac; }
G=plugins/herdr-agent-org-grok
fail=0
err() { echo "herdr-parity: $*"; fail=1; }

for s in orchestrator herdr-worker replacer org-audit herdr; do
  [ -f "$(csk $s)" ] || err "missing $(csk $s)"
  [ -f "$G/skills/$s/SKILL.md" ] || err "missing $G/skills/$s/SKILL.md"
done
[ "$fail" = 0 ] || { echo "herdr-parity: FAILED (missing files)"; exit 1; }

# Shared-mechanism twins must stay byte-identical (lore mark 106). build-slot
# and ghost-probe.sh diverged when the claude member took the Jev fork
# (claudecode-jev-marketplace); waker-ctl is still the same file.
for f in scripts/waker-ctl; do
  cmp -s "$C/$f" "$G/$f" || err "twin scripts diverged: $f (must be byte-identical)"
done

# LAW parity: number + title, where the title is everything from "**L<n> "
# to the first ".**" (the law body follows on the same line).
laws() {
  awk -F'\\.\\*\\*' '/^- \*\*L[0-9]+ /{ sub(/^- \*\*/, "", $1); print $1 }' "$1"
}
# Known divergence: the Jev fork rewrote L11 (NO COMPOSER, EVER) where grok
# keeps SEND SAFETY; the L-number still matches, the title is excluded.
cl=$(laws "$(csk orchestrator)" | sed 's/^L11 .*/L11/')
gl=$(laws "$G/skills/orchestrator/SKILL.md" | sed 's/^L11 .*/L11/')
if [ "$cl" != "$gl" ]; then
  err "orchestrator LAW sets differ (number + title must match):"
  a=$(mktemp "${TMPDIR:-/tmp}/herdr-parity.XXXXXX")
  b=$(mktemp "${TMPDIR:-/tmp}/herdr-parity.XXXXXX")
  printf '%s\n' "$cl" > "$a"
  printf '%s\n' "$gl" > "$b"
  diff "$a" "$b" | sed 's/^/  /'
  rm -f "$a" "$b"
fi

# Invariant phrases: literal, case-sensitive, must appear in the named file.
need() {
  f=$1; shift
  for p in "$@"; do
    grep -qF -- "$p" "$f" || err "$f missing invariant: $p"
  done
}
both() {
  s=$1; shift
  need "$(csk $s)" "$@"
  need "$G/skills/$s/SKILL.md" "$@"
}

both orchestrator \
  "CONTRACT, NOT A MENU" \
  "RELAY DOORBELL AS EVENT" \
  "relay_await" \
  "relay_send" \
  "relay_consume" \
  "Consume ONLY after acting" \
  "STAY RESIDENT" \
  "ACCEPT SEQUENCE" \
  "binding exactly as the LAWS" \
  "Peer orchestrators" \
  "test -n \"\${HERDR_ORG_ROOT" \
  "feature-loop-skill" \
  "Bounce loop (bounded)" \
  "[BOUNCE <r>/3]" \
  "TIER BY BRIEF" \
  "BRIEF HYGIENE" \
  "TRANSCRIPTION-GRADE" \
  "MINOR-DEFERRED" \
  "READY:" \
  "Rationalizations" \
  "[RING g<gen>]" \
  "NOTHING TO DO IS NOT A QUESTION" \
  "SAME-CALL RULE" \
  "ACCEPT-PENDING" \
  "NO WILDCARD BULK ACTIONS" \
  "RULINGS CITE THEIR SOURCE LINE" \
  "TRIAGE FIRST, LOAD LATE" \
  "TRIAGE BLOCK" \
  "AWAIT CEILING" \
  "TASK-BACKED AWAIT" \
  "guide-gate:" \
  "THE NUDGE NET" \
  "[RELAY-NUDGE]" \
  "TURN-ENTRY BACKLOG CHECK" \
  "Re-measure any pre-dispatch estimate" \
  "reason too much"
both herdr-worker \
  "contract, not a menu" \
  "STAY RESIDENT" \
  "relay_send" \
  "relay_await" \
  "guide-gate:" \
  "relay unavailable at close-out" \
  "[RELAY-NUDGE]" \
  "durable ENQUEUE" \
  "BODIES GO THROUGH A FILE" \
  "feature-loop-skill" \
  "fix ONLY the pasted findings"
both replacer \
  "contract, not a menu"
both org-audit \
  "contract, not a menu" \
  "waker-ctl list" \
  "CONTRACT:"
# ghost-probe: grok only (the Jev fork dropped it from herdr-control).
both herdr \
  "HERDR_ENV"
need "$G/skills/herdr/SKILL.md" "ghost-probe"

need "$C/hooks/hooks.json" "UserPromptSubmit" "org-ack-submit" "startup|resume"
need "$G/hooks/hooks.json" "startup|resume"

# Claude-only surfaces (native advisor + opusplan, architect, reviewer
# template, and the native ping plane — SendMessage/ListAgents exist only in
# Claude Code, so no grok equivalent): these bind the claude side alone —
# promoting one into `both` means porting the mechanism first, not the prose.
need "$(csk orchestrator)" "PLAN MODE" "--advisor opus" \
  "THE NATIVE PING" "NATIVE-ADDRESS HANDSHAKE" "PING FOLLOW-UP" "ListAgents"
need "$(csk herdr-worker)" "INBOUND PINGS" "PING FOLLOW-UP"
need "$(csk herdr-setup)" "S2c" "crossSessionInbound" "PING_OK"
need "$(csk architect)" "TRANSCRIPTION-GRADE" "DRY-READ-CLEAN" "blueprint" "Base: <repo>@"
need "$C/templates/reviewer-brief.md" "READY:" "CANNOT-VERIFY"
need "$C/scripts/dispatch-worker" "ADVISOR_UP"
need "$C/scripts/conduct" "opusplan"
need "$C/scripts/orgclaude" "DEPRECATED shim"
need "$(csk fleet)" "ORGS, not lanes" "REPORT-BACK CONTRACT" "board_deleted:false" "NOTHING TO DO IS NOT A QUESTION" "NATIVE PING"
need "$C/scripts/fleet-ctl" "board_is_empty" "already_running"
need "$C/scripts/doorbell" "runtime" "acks"
need "$C/hooks/org-ack-submit.sh" "UserPromptSubmit" "acks"

if [ "$fail" = 0 ]; then
  echo "herdr-parity: OK"
else
  echo "herdr-parity: FAILED"
  exit 1
fi
