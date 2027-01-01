# Handshake

When you switch coding agents partway through a task, the next one can't see what you asked for. Handshake is a small plugin for Claude Code, Codex and Antigravity that loads one short rule into every session: before stopping with work unfinished, write every remaining requirement to `HANDOFF.md`. The next agent reads that file and continues. Agents may also create the file during multi-step work, in case the session is cut off.

<img src="docs/demo.gif" width="480" alt="Demo: Claude Code gets the full instructions for two files, writes the first, and leaves the remaining requirements in HANDOFF.md. Codex is then told only to finish the unfinished work in the folder, and writes the second file to those requirements.">

*Replay of a real run on 2026-12-30, with the waiting time cut.*

- **Rule:** Loads automatically at the start of each session. Read it in [`rules/AGENTS.md`](plugins/handshake-handoff/rules/AGENTS.md).
- **Skill:** Adds a `handoff` skill for writing or picking up a handoff when you ask.
- **Nothing else:** No network requests, no background process, and no changes to your own instruction files.

## Example

You ask one agent for two files, and it stops after the first. It leaves this behind:

```markdown
# Handoff

## Current status
- `owls.md` is done. `wrens.md` is not started.

## Remaining requirements
- `wrens.md`: one level 1 heading and four bullets of ten words at most.
- End it with this exact line: Small bird, loud song.
- Do not mention eagles in either file.

## Next step
- Write `wrens.md`.
```

Open the same folder in another agent and say "Finish the unfinished work in this folder."

## Install

You need Git and the command-line tool for at least one agent: `claude`, `codex` or `agy`. Start a new session after installing.

**Claude Code:**

```sh
claude plugin marketplace add momsk/handshake
claude plugin install handshake-handoff@momsk
```

**Codex:**

```sh
codex plugin marketplace add momsk/handshake
codex plugin add handshake-handoff@momsk
```

Then trust the startup hook. **The rule is off until you do.**

- **Command line:** Start `codex`. At "Hooks need review", choose Review hooks, open SessionStart and press `t`. If you skipped that screen, type `/hooks` inside Codex.
- **Desktop app:** Open Settings > Hooks.

**Antigravity:**

```sh
agy plugin install https://github.com/momsk/handshake
```

### Check that it loaded

Start a new session and ask:

> Quote the first sentence of the shared handoff rule you were given. Don't open any files.

The answer should start with "Before changing project files, read HANDOFF.md".

## Update

Run only the line for the agent you use.

```sh
claude plugin marketplace update momsk && claude plugin update handshake-handoff@momsk
codex plugin marketplace upgrade momsk
agy plugin install https://github.com/momsk/handshake
```

- **Codex:** It also updates the plugin by itself. After a plugin update it skips the hook until you trust it again.
- **To stay on one version in Codex:** Run `codex plugin marketplace remove momsk`, then `codex plugin marketplace add momsk/handshake@v0.2.4` and `codex plugin add handshake-handoff@momsk`.

## Remove

Run only the line for the agent you use.

```sh
claude plugin uninstall handshake-handoff@momsk && claude plugin marketplace remove momsk
codex plugin remove handshake-handoff@momsk && codex plugin marketplace remove momsk
agy plugin uninstall handshake-handoff
```

This leaves any `HANDOFF.md` files in your projects.

## Use the skill

You don't need it for the rule to work. Use it when you want a handoff written or checked right away.

| Agent | How to call it |
|---|---|
| Claude Code | `/handshake-handoff:handoff` |
| Codex | `/skills`, or type `$` and pick `handoff` |
| Antigravity | `/handoff` |

## Privacy and safety

- **What gets written:** Agents summarize your request in plain text. The rule tells them to leave out secrets and personal data, but check the file yourself.
- **Who sees it:** The next agent you use sends the file to its own provider.
- **Projects you didn't write:** An agent will read a `HANDOFF.md` that comes with a repo you clone. The rule tells it to treat the file as notes and ask before going beyond your request, but an instruction like that is not a security control. Read the file before you start.
- **Publishing:** Look for `HANDOFF.md` before you push, package or deploy a project.

## Git and worktrees

Agents leave `HANDOFF.md` uncommitted unless you or the project say otherwise, but `git add -A` will include it. To keep it out of one repo's commits, including its subfolders and worktrees:

```sh
echo 'HANDOFF.md' >> "$(git rev-parse --git-path info/exclude)"
```

An uncommitted file doesn't reach new worktrees, new clones, cloud agents or teammates. Copy it over, or ask the agent to commit it.

## Limits

- **It's an instruction, not a guarantee:** Models can skip or misread it. If a session is cut off before the agent writes the file, there is no handoff.
- **One file for each folder:** The rule uses the folder the session started in, so open the next agent in the same one. Two sessions in the same folder share the file. Use separate worktrees for parallel work.
- **Cost:** The rule adds roughly 350 tokens to each session.
- **Not tested:** Windows, Linux and cloud agents.

## Tested with

Tested on macOS on 2026-12-30 and 2026-12-31, with small made-up tasks and a handful of runs for each case.

| Agent | Version | Result |
|---|---|---|
| Claude Code | 2.1.358 | Passed every relay and edge case with plugin 0.2.3. With 0.2.4, 6 of 6 relays with Codex were finished to the brief, and the finished requirements were cleared each time. |
| Codex | 0.180.0 | Passed every relay and edge case with plugin 0.2.3. The 0.2.4 relays above used the startup hook. In 1 of them, Codex also copied a limit meant only for its own session into the handoff. |
| Antigravity | 1.6.6 | Installs 0.2.4, but no relay has been run with it yet. Passed 2 of 2 runs with plugin 0.2.3, one writing a handoff and one finishing it, both started in a subfolder. With 0.2.1 on version 1.6.5, runs without prompts often stopped there. |

See [CONTRIBUTING.md](CONTRIBUTING.md) to run the tests yourself.

## Licence

[MIT](LICENSE). Independent project, not affiliated with or endorsed by Anthropic, OpenAI or Google. Product names belong to their owners.
