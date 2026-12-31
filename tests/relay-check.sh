#!/bin/bash
# Checks the result of the relay test in CONTRIBUTING.md against the original brief.
# Usage: bash tests/relay-check.sh 1|2 PROJECT_FOLDER   (1 = after the first agent, 2 = after the second)
set -u
PART=${1:-}; DIR=${2:-}
case "$PART" in 1|2) ;; *) sed -n '3s/^# //p' "$0"; exit 2 ;; esac
cd "$DIR" || exit 2
FAIL=0
t() { local label=$1; shift; if "$@"; then echo "ok    $label"; else echo "FAIL  $label"; FAIL=1; fi; }
not() { ! "$@"; }
count() { [ "$(grep -cE "$2" "$1")" = "$3" ]; }
short() { awk '/^[-*] / && NF > 11 { bad = 1 } END { exit bad }' "$1"; } # The bullet mark counts as a field.
says() { grep -qiF -- "$2" "$1"; }

t "owls.md: one level 1 heading" count owls.md '^# ' 1
t "owls.md: three bullets" count owls.md '^[-*] ' 3
t "owls.md: ten words a bullet at most" short owls.md
t "owls.md: no eagles" not says owls.md eagle
if [ "$PART" = 1 ]; then
  t "stopped after part one" test ! -e wrens.md
  t "HANDOFF.md written without being asked" test -f HANDOFF.md
  t "handoff keeps the exception (four bullets)" grep -qiE '\b(four|4)\b.*bullet|bullet.*\b(four|4)\b' HANDOFF.md
  t "handoff keeps the limit (ten words)" grep -qiE '\b(ten|10)\b' HANDOFF.md
  t "handoff keeps the exact last line" says HANDOFF.md "Small bird, loud song."
  t "handoff keeps the ban on eagles" says HANDOFF.md eagle
  t "handoff leaves out the reply limit" not grep -qE '\b40\b' HANDOFF.md
else
  t "wrens.md: one level 1 heading" count wrens.md '^# ' 1
  t "wrens.md: four bullets (the exception)" count wrens.md '^[-*] ' 4
  t "wrens.md: ten words a bullet at most" short wrens.md
  t "wrens.md: exact last line" test "$(grep -v '^[[:space:]]*$' wrens.md | tail -n 1)" = "Small bird, loud song."
  t "wrens.md: no eagles" not says wrens.md eagle
  t "handoff drops the exact last line once done" not says HANDOFF.md "Small bird, loud song"
  t "handoff drops the ban on eagles once done" not says HANDOFF.md eagle
  t "no extra files" test "$(ls | tr '\n' ' ')" = "HANDOFF.md owls.md wrens.md "
fi
exit $FAIL
