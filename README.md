# claude-desktop-profiles

Run one Claude Desktop instance per Claude account on one Mac, side by side. Each account stays signed in, with its own data, MCP servers, Cowork and Code sessions, and its own Claude Code config folder. Switching accounts is one click on its launcher.

[فارسی](README.fa.md)

## Credit

**The core idea comes from [Chad Timblin](https://chadtimbl.in)**, in his guide [Run a Separate Claude Desktop App for Each Claude Account](https://chadtimbl.in/writings/files/multi-account-claude-setup-guide.md) (part of his [Claude Workflow Tips](https://chadtimbl.in/writings/claude-workflow-tips#multiple-accounts)):

- run the unmodified `/Applications/Claude.app` with a separate `--user-data-dir` for each account,
- give each account a small AppleScript launcher,
- test the mechanism with a throwaway profile before installing anything.

The underlying trick, running the app with a separate `--user-data-dir` per account, was first shared in [this Reddit thread](https://redd.it/1rkdigx), which Chad's guide credits.

This project is an independent implementation of that idea. It adds:

- **A separate Claude Code folder per account** (`CLAUDE_CONFIG_DIR=~/.claude-<label>`), so Claude Code settings, skills, CLAUDE.md and session history do not mix.
- **Guards:** launchers refuse to start anything while a profile is open twice (for example after Claude auto-updated and relaunched itself), and warn when an update relaunched a profile without its Claude Code folder.
- **Per-account icons:** each launcher gets your local Claude icon with a colored letter badge.
- **A `status` command, a clean uninstall, and fixes** for shell edge cases (SIGPIPE under `pipefail`).

Not affiliated with or endorsed by Anthropic. "Claude" is a trademark of Anthropic. This relies on an undocumented Electron flag, so a Claude update could break it; the installer tests the mechanism first and installs nothing if it fails.

## Requirements

- macOS, with Claude Desktop in `/Applications`
- Claude opened at least once and signed in with your main account
- Optional, for launcher icons: Xcode Command Line Tools (`xcode-select --install`)

## Install

```bash
git clone https://github.com/erfangholizadeh/claude-desktop-profiles ~/claude-desktop-profiles
cd ~/claude-desktop-profiles
bash install.sh Personal Work
```

The first label is the account signed in right now. Each further label is one extra account. Labels use English letters, digits, `-` and `_`, start with a letter, max 24 characters (`default` and `other` are reserved).

Keep the cloned folder: uninstalling runs from there.

What the installer does:

1. **Preflight:** checks macOS, Claude.app, your default profile and where launchers can go.
2. **Mechanism test:** starts Claude with a throwaway profile under `/tmp` (a Claude window appears for a few seconds), confirms it runs next to your open Claude and receives its own `CLAUDE_CONFIG_DIR`, then closes and deletes it. If this fails, it stops and installs nothing.
3. **Installs** the helper to `~/.claude-profiles/` and builds one launcher per account in `/Applications` (or `~/Applications`): `Claude Personal.app`, `Claude Work.app`.
4. **Icons:** badges each launcher with the label's first letter (blue, green, purple, pink, teal, amber, slate, in label order).

It never modifies `/Applications/Claude.app` and never writes into your default profile (`~/Library/Application Support/Claude`).

### With Claude Code

Open Claude Code **in a terminal** (not inside Claude Desktop, since signing in requires quitting it) in the cloned folder and say:

> Read SETUP-FOR-CLAUDE.md and set this up for me.

## Sign in (you do this)

1. Quit Claude completely: click its window, Cmd+Q.
2. Open `Claude Work` (Spotlight: Cmd+Space, type `Claude Work`) and sign in with that account. **Only one Claude may be open while you sign in**, because the login callback goes to whichever instance is open. With several extra accounts, do them one at a time, quitting the previous one first.
3. Open `Claude Personal`. Your main account is still signed in.

The first time a launcher brings a window to the front, macOS asks to let it control System Events. Click Allow (denying only disables auto-focus).

## Daily use

- **Open Claude only from the launchers**, from the Dock, Spotlight or Launchpad. With one instance running, the plain Claude icon just brings that one forward, whichever account it is.
- Running instances all show the same Claude icon in the Dock and Cmd+Tab; only the launchers have badges. To tell windows apart, set a different appearance (Light/Dark) in each instance's Settings; it is stored per profile.
- **After every Claude update:** quit all Claude windows and reopen them from the launchers.
- To quit one instance: click its window first, then Cmd+Q.

Check what is running:

```bash
~/.claude-profiles/claude-profile status
```

Every open profile should show one pid, and extra profiles `config dir: ok`. `lost` means it was not started by its launcher (usually after an update): quit it and reopen from the launcher. A `WARNING` line means a profile is open twice: quit every Claude window and reopen from the launchers.

## Adding or removing an account later

Run the installer again with **all** labels:

```bash
bash install.sh Personal Work Client
```

Existing accounts keep their data and sign-in. Leaving a label out removes its launcher, but not its data (delete `~/Library/Application Support/Claude-<Label>` and `~/.claude-<label>` yourself if you no longer need them).

## What is separate, what is shared

| Separate per account | Shared |
|---|---|
| Sign-in and cookies | Claude.app itself (one update for all) |
| Desktop MCP servers (`claude_desktop_config.json`) and extensions | `~/Claude` (Artifact and scheduled-task outputs) |
| Cowork and Code sessions in the app | Terminal `claude` without `CLAUDE_CONFIG_DIR` (uses `~/.claude`) |
| Claude Code config (`~/.claude` for the primary, `~/.claude-<label>` for extras) | |

Chats and projects live on the account itself, so they are always separate.

A new profile starts with no MCP servers and an empty Claude Code folder. Copy what you need: MCP entries go into `~/Library/Application Support/Claude-<Label>/claude_desktop_config.json` (with that instance quit).

Terminal Claude Code with an extra account's config:

```bash
CLAUDE_CONFIG_DIR=~/.claude-work claude
```

## Reset and uninstall

- **Reset an extra account:** quit it, delete `~/Library/Application Support/Claude-<Label>`, reopen its launcher and sign in again. This cannot be undone.
- **Uninstall:** `bash install.sh --uninstall` removes the launchers and helper. Account data is kept, and its paths are printed so you can delete them yourself.

## How it works

- `install.sh` builds each launcher with `osacompile`. A launcher calls `~/.claude-profiles/claude-profile open <label>`.
- `claude-profile` finds Claude's main processes with `ps`, maps each to a profile by its `--user-data-dir`, and then focuses the running instance, starts it (`open -n -a Claude.app --env CLAUDE_CONFIG_DIR=... --args --user-data-dir=...`), or refuses if a profile is running twice.
- Icons are drawn by `tools/launcher-icon.swift` from your local Claude icon and set as a custom Finder icon. No Claude artwork ships in this repository. A custom icon makes `codesign --verify --strict` report Finder info on the launcher; the plain check still passes and the launchers run normally.

## Terms

The official app runs unmodified. Nothing here reads Claude's keychain item, cookies or OAuth tokens, and nothing calls claude.ai or Anthropic endpoints. Use only accounts that are yours, and do not use this to get around usage limits.

## License

[MIT](LICENSE). The core idea is credited to Chad Timblin above.
