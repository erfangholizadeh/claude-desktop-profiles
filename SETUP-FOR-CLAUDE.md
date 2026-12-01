# Setup instructions for Claude Code

The user cloned this repository and asked you to set it up. Read this whole file, and README.md, before acting. Use the scripts in this repository as they are; do not rewrite or "improve" them.

## Ground rules (non-negotiable)

1. **Never modify, move, rename, copy or re-icon `/Applications/Claude.app`.** Every launcher points at the one real app, so auto-updates keep working.
2. **Never write into the default profile** `~/Library/Application Support/Claude`. It stays the primary account's home.
3. **Never launch the same profile twice.** Claude Desktop on macOS has no single-instance lock: two processes on one `--user-data-dir` can corrupt it. Do not open the launchers yourself.
4. **Sign-ins are the user's job.** Never handle passwords. Sign-ins must happen with only one Claude instance running, because the `claude://` login callback goes to whichever instance is open.
5. **Mind your own runtime.** If you are running inside the Claude Desktop app, quitting it ends your session. Hand every step that needs Claude quit to the user as written instructions. If your sandbox cannot reach `~/Library` or `/Applications`, tell the user to run this from Claude Code in a terminal.
6. **Nothing destructive.** The installer removes only its own throwaway test profile and launchers it built itself. Do not delete account data.
7. **No usage-reading, cookie or token code.** Never read Claude's keychain item, cookies or OAuth tokens, and never call claude.ai or Anthropic endpoints.

## Step 1: Labels

Ask the user for a label for the account signed in right now (default `Personal`) and one label per extra account (default `Work`). Labels: English letters, digits, `-`, `_`, starting with a letter, max 24 characters, not `default` or `other`. If they already ran the installer before, ask for all labels, old and new: a label left out loses its launcher.

## Step 2: Run the installer

Check the scripts parse (`bash -n install.sh && bash -n claude-profile`). Tell the user a test Claude window will appear for a few seconds, then run from the repository folder:

```bash
bash install.sh <PrimaryLabel> <ExtraLabel> [<ExtraLabel2> ...]
```

If the mechanism test fails, it stops and installs nothing: report the message and do not try workarounds (no app copies, no folder swapping). If it fails partway after the test, show the error; re-running is safe. Icon warnings are not failures: without Xcode Command Line Tools the launchers keep the default icon.

## Step 3: Hand off the sign-in

Give the user the "Sign in" steps from README.md and wait. Remind them to sign in with only one Claude open, one extra account at a time, and to click Allow when macOS asks about System Events.

## Step 4: Per-account things (check, don't assume)

- **Follow the login automatically:** chats, projects, account-level connectors.
- **Desktop MCP servers do not follow.** Ask which ones each extra account needs. Copy those entries from `~/Library/Application Support/Claude/claude_desktop_config.json` into `~/Library/Application Support/Claude-<Label>/claude_desktop_config.json` only after the user signed in there once, with that instance quit; then the user relaunches it from its launcher.
- **Claude Code config:** each extra account uses `~/.claude-<label>`, which starts empty. Copy items from `~/.claude` only if the user asks. Terminal equivalent: `CLAUDE_CONFIG_DIR=~/.claude-<label> claude`.
- **Still shared, tell the user:** `~/Claude` (Artifact and scheduled-task outputs) and terminal `claude` without `CLAUDE_CONFIG_DIR`.

## Step 5: Verify

After the user signed in and opened the launchers:

```bash
~/.claude-profiles/claude-profile status
```

Expected: each open profile `running` with exactly one pid, and `config dir: ok` for extra profiles (`unknown` is fine: macOS hid the environment). `lost` means it was not started by its launcher: have the user quit it and reopen it from the launcher. Any `WARNING` line means a profile is open twice: have the user quit every Claude window and reopen from the launchers.

## Rules to repeat to the user at the end

- Sign in with only one Claude open.
- Always open Claude from the launchers.
- After every Claude update: quit all Claude windows, reopen from the launchers.
- To quit one instance: click its window first, then Cmd+Q.
- Uninstall: `bash install.sh --uninstall` (keeps account data and prints its paths).
