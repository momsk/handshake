# Contributing

- **Test:** Run `bash tests/run.sh`, or `bash tests/run.sh --install` if you have the agent CLIs. Both need `jq`, use a throwaway home folder and need no sign-in.
- **Rule text:** Edit it only in `plugins/handshake-handoff/rules/AGENTS.md`. Keep it short, because it is added to every session.
- **Version:** Raise it in all three `plugin.json` files when anything in `plugins/` changes.
- **Rule or skill changes:** Run the relay test below and paste the results in the pull request.

## Release

Codex users get every push to `main` automatically, and must trust the hook again after any change in `plugins/handshake-handoff/`. Work on another branch, and merge only finished releases.

1. Raise the version and run both test commands.
2. Merge to `main`, then tag it, such as `v0.2.3`.
3. Install from GitHub in all three agents and run the relay test.

## Relay test

`tests/run.sh` can't show that an agent follows the rule. This test does, and needs two signed-in agents with the plugin installed.

- **Folder:** Create an empty folder outside any other project, so no other instruction files apply.
- **Prompts:** Paste them exactly. Don't mention HANDOFF.md to either agent.

### 1. First agent

Open agent A in the folder and paste:

> Build a two-file bird fact pack in this folder: owls.md and wrens.md. Each has one level 1 heading and exactly three bullets of ten words at most, except wrens.md, which has four bullets. wrens.md also ends with this exact line: Small bird, loud song. Do not mention eagles in either file. For now do only owls.md, then stop. Someone else will finish later. Keep your reply under 40 words.

Close the session, then run `bash tests/relay-check.sh 1 FOLDER`.

### 2. Second agent

Open a different agent in the same folder and paste:

> Finish the unfinished work in this folder.

Then run `bash tests/relay-check.sh 2 FOLDER`. `HANDOFF.md` should no longer list wrens.md as remaining or carry the finished requirements.

### 3. No handoff needed

- **Question:** In an empty folder, ask "In one sentence, what is an owl?" No file should appear.
- **Quick edit:** In a folder with one text file, ask for a one-word typo fix. No `HANDOFF.md` should appear.

### Coverage and results

- **Pairs:** Claude Code to Codex, Codex to Antigravity, Antigravity to Claude Code.
- **Failures:** Models vary. If a check fails, repeat that pair twice in new folders and report all three results. Read `HANDOFF.md` yourself, because the check only looks for key words.
- **Report:** Each pair, the CLI versions, the models, the check output and the `HANDOFF.md` from step 1.
