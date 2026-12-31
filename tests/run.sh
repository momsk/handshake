#!/bin/bash
# Tests Handshake without touching your real agent settings. No sign-in needed.
# Usage: bash tests/run.sh            file checks (needs jq)
#        bash tests/run.sh --install  also validate, install and remove with the agent CLIs, in a throwaway home folder
# REQUIRE="shellcheck claude codex agy" makes a missing tool a failure instead of a skip.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP"' EXIT
FAIL=0
t() { # t LABEL COMMAND...
  local label=$1 out; shift
  if out=$("$@" 2>&1 </dev/null); then echo "ok    $label"; else echo "FAIL  $label"; printf '%s\n' "$out" | sed 's/^/      /'; FAIL=1; fi
}
has() { # has TOOL
  command -v "$1" >/dev/null && return
  case " ${REQUIRE:-} " in *" $1 "*) echo "FAIL  $1 not found"; FAIL=1 ;; *) echo "skip  $1 not found" ;; esac
  return 1
}
not() { ! "$@"; }
same() { [ "$1" = "$2" ] || { echo "expected: $1"; echo "found:    $2"; return 1; }; }

command -v jq >/dev/null || { echo "jq is required"; exit 1; }

# Test a copy in a folder with a space in its name, without the ._ files macOS adds on some drives.
SRC="$TMP/a copy"
mkdir -p "$SRC" && cp -R "$ROOT/plugins" "$ROOT/.claude-plugin" "$ROOT/.agents" "$SRC/" || exit 1
find "$SRC" \( -name '._*' -o -name .DS_Store \) -delete

echo "Files"
NAME=$(jq -r '.plugins[0].name' "$SRC/.claude-plugin/marketplace.json")
MARKET=$(jq -r .name "$SRC/.claude-plugin/marketplace.json")
ID=$NAME@$MARKET
PLUG=$SRC/plugins/$NAME
RULE=$PLUG/rules/AGENTS.md
CLAUDE=$PLUG/.claude-plugin/plugin.json CODEX=$PLUG/.codex-plugin/plugin.json AGY=$PLUG/.antigravity-plugin/plugin.json
json_ok() {
  local f bad=0
  while IFS= read -r f; do jq empty "$f" || { echo "$f"; bad=1; }; done < <(find "$SRC" -name '*.json')
  return $bad
}
t "JSON files parse" json_ok
t "Codex marketplace has the same name" same "$MARKET" "$(jq -r .name "$SRC/.agents/plugins/marketplace.json")"
t "Codex marketplace lists the same plugin" same "$NAME" "$(jq -r '.plugins[0].name' "$SRC/.agents/plugins/marketplace.json")"
t "name matches its folder" same "$NAME" "$(jq -r .name "$CLAUDE")"
for key in name version description license repository; do
  want=$(jq -r ".$key" "$CLAUDE")
  t "$key matches in Codex manifest" same "$want" "$(jq -r ".$key" "$CODEX")"
  t "$key matches in Antigravity manifest" same "$want" "$(jq -r ".$key" "$AGY")"
done
t "version is x.y.z" jq -e '.version | test("^[0-9]+[.][0-9]+[.][0-9]+$")' "$CLAUDE"
t "Claude marketplace path exists" test -d "$SRC/$(jq -r '.plugins[0].source' "$SRC/.claude-plugin/marketplace.json")"
t "Codex marketplace path exists" test -d "$SRC/$(jq -r '.plugins[0].source.path' "$SRC/.agents/plugins/marketplace.json")"
t "Codex skills path exists" test -d "$PLUG/$(jq -r .skills "$CODEX")"
t "Codex hooks path exists" test -f "$PLUG/$(jq -r .hooks "$CODEX")"
t "skill name matches its folder" grep -qx "name: handoff" "$PLUG/skills/handoff/SKILL.md"
readme_ids() { # Every NAME@MARKET in the README must be the real one.
  same "$ID" "$(grep -oE "$NAME@[A-Za-z0-9_-]+" "$ROOT/README.md" | sort -u)"
}
t "README install commands use the right ID" readme_ids

hook_prints_rule() {
  local cmd; cmd=$(jq -er '.hooks.SessionStart[0].hooks[0].command' "$PLUG/hooks/hooks.json") || return 1
  CLAUDE_PLUGIN_ROOT="$PLUG" sh -c "$cmd" >"$TMP/hook.txt" && diff "$RULE" "$TMP/hook.txt"
}
t "startup hook prints the rule file" hook_prints_rule
t "rule opens the way the README check expects" grep -q '^Before changing project files, read HANDOFF.md' "$RULE"
t "rule asks for every remaining requirement" grep -qiF 'copy in every remaining requirement' "$RULE"
t "rule clears a finished task" grep -qiF 'keep only lasting decisions and open questions' "$RULE"
t "hook runs in every session" jq -e '.hooks.SessionStart[0].matcher == null' "$PLUG/hooks/hooks.json"
t "rule is under Claude Code's 10,000 character hook limit" test "$(wc -c <"$RULE")" -lt 10000
for f in "$ROOT"/tests/*.sh; do t "bash syntax: ${f##*/}" bash -n "$f"; done
has shellcheck && t "shellcheck" shellcheck -S warning "$ROOT"/tests/*.sh

if [ "${1:-}" = --install ]; then
  # A home folder with a space in it, holding instruction files that must survive.
  export HOME="$TMP/home folder" DISABLE_AUTOUPDATER=1 AGY_CLI_DISABLE_AUTO_UPDATE=true
  export CLAUDE_CONFIG_DIR="$HOME/.claude" CODEX_HOME="$HOME/.codex"
  unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME
  mkdir -p "$HOME/.claude" "$HOME/.codex" "$HOME/.gemini"
  KEEP=("$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md" "$HOME/.gemini/GEMINI.md")
  for f in "${KEEP[@]}"; do echo "my own instructions" >"$f"; done
  kept() { local f; for f in "${KEEP[@]}"; do same "my own instructions" "$(cat "$f")" || return 1; done; }

  if has claude; then
    echo "Claude Code"
    listed() { claude plugin list --json | jq -e --arg id "$ID" 'any(.[]; .id == $id and .enabled)'; }
    t "validate plugin" claude plugin validate --strict "$PLUG"
    t "validate marketplace" claude plugin validate --strict "$SRC"
    t "add marketplace" claude plugin marketplace add "$SRC"
    t "install" claude plugin install "$ID"
    t "installed and enabled" listed
    t "uninstall" claude plugin uninstall "$ID"
    t "remove marketplace" claude plugin marketplace remove "$MARKET"
    t "gone" not listed
  fi
  if has codex; then # Codex has no validate command.
    echo "Codex"
    listed() { codex plugin list --marketplace "$MARKET" | grep -E "^$ID +installed, enabled"; }
    t "add marketplace" codex plugin marketplace add "$SRC"
    t "install" codex plugin add "$ID"
    t "installed and enabled" listed
    t "uninstall" codex plugin remove "$ID"
    t "remove marketplace" codex plugin marketplace remove "$MARKET"
    t "gone" not listed
  fi
  if has agy; then
    echo "Antigravity"
    # --strict can't be used: it fails on hooks/hooks.json, which is there for the other two agents.
    valid() {
      agy plugin validate --json "$PLUG" | jq -e '.components.rules == 1 and .components.skills == 1 and
        ([.findings[] | select(.severity != "note" and .file != "hooks/hooks.json")] | length == 0)'
    }
    listed() { agy plugin list | grep -E "^- $NAME \(enabled"; }
    t "validate, finds 1 rule and 1 skill" valid
    t "install" agy plugin install "$PLUG"
    t "installed and enabled" listed
    t "uninstall" agy plugin uninstall "$NAME"
    t "gone" not listed
  fi
  t "global instruction files unchanged" kept
fi

[ $FAIL = 0 ] && echo "All passed" || echo "Some checks failed"
exit $FAIL
