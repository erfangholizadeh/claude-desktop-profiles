#!/bin/bash
# Claude Desktop: one isolated instance per account, on one Mac.
#
# Based on "Run a Separate Claude Desktop App for Each Claude Account"
# (Chad Timblin), with two additions:
#   1. every extra profile also gets its own CLAUDE_CONFIG_DIR (~/.claude-<label>),
#      so Claude Code settings, skills and session history do not mix;
#   2. the launchers refuse to start anything while a profile is open twice,
#      and warn when an update relaunched a profile without its config dir.
#
# Usage:
#   ./install.sh                      primary "Personal", second account "Work"
#   ./install.sh Personal Work Client primary label first, then one label per extra account
#   ./install.sh --uninstall          remove launchers and helper (keeps all account data)
#
# It never touches /Applications/Claude.app or the default profile
# (~/Library/Application Support/Claude).

set -euo pipefail

APP="/Applications/Claude.app"
SUPPORT="$HOME/Library/Application Support"
BASE="$HOME/.claude-profiles"
HERE="$(cd "$(dirname "$0")" && pwd)"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
ok()   { printf '  \033[32mOK\033[0m  %s\n' "$*"; }
warn() { printf '  \033[33m!!\033[0m  %s\n' "$*"; }
die()  { printf '\n\033[31mSTOP:\033[0m %s\n' "$*" >&2; exit 1; }
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# ---------------------------------------------------------------- uninstall
if [ "${1:-}" = "--uninstall" ]; then
    say "Removing launchers and helper"
    if [ -f "$BASE/launchers" ]; then
        while IFS= read -r app; do
            [ -n "$app" ] || continue
            if [ -d "$app" ]; then rm -rf "$app"; ok "removed $app"; fi
        done < "$BASE/launchers"
    fi
    kept=""
    if [ -f "$BASE/profiles" ]; then
        while IFS= read -r l; do
            [ -n "$l" ] || continue
            kept="$kept
    $SUPPORT/Claude-$l
    $HOME/.claude-$(lower "$l")"
        done < "$BASE/profiles"
    fi
    rm -rf "$BASE"
    ok "removed $BASE"
    echo
    echo "Account data was kept. Delete these yourself if you no longer need them:$kept"
    exit 0
fi

# ---------------------------------------------------------------- inputs
PRIMARY="${1:-Personal}"
[ $# -gt 0 ] && shift
[ $# -eq 0 ] && set -- Work
EXTRAS=("$@")

valid_label() { printf '%s' "$1" | grep -qE '^[A-Za-z][A-Za-z0-9_-]{0,23}$'; }

valid_label "$PRIMARY" || die "Bad label '$PRIMARY'. Use letters, digits, - or _, starting with a letter."
seen=" $(lower "$PRIMARY") "
for l in "${EXTRAS[@]}"; do
    valid_label "$l" || die "Bad label '$l'. Use letters, digits, - or _, starting with a letter."
    case "$(lower "$l")" in default|other) die "'$l' is a reserved name, pick another." ;; esac
    case "$seen" in *" $(lower "$l") "*) die "Label '$l' is used twice (labels are not case sensitive)." ;; esac
    seen="$seen$(lower "$l") "
done

# ---------------------------------------------------------------- preflight
say "Preflight"
[ "$(uname)" = "Darwin" ] || die "This script is for macOS."
[ -d "$APP" ] || die "Claude.app is not in /Applications."
VER=$(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo unknown)
ok "Claude Desktop $VER"
[ -d "$SUPPORT/Claude" ] || die "Default profile not found. Open Claude once and sign in with your main account, then run this again."
ok "default profile exists (it stays as it is, for '$PRIMARY')"
command -v osacompile >/dev/null || die "osacompile not found."
[ -f "$HERE/claude-profile" ] || die "claude-profile helper missing next to install.sh."

for l in "${EXTRAS[@]}"; do
    if [ -d "$SUPPORT/Claude-$l" ]; then
        warn "profile folder Claude-$l already exists: kept as is (if it is already signed in, no new sign-in is needed)"
    fi
    if [ -d "$HOME/.claude-$(lower "$l")" ]; then
        warn "~/.claude-$(lower "$l") already exists: it will be reused as the Claude Code folder for '$l'"
    fi
done

if [ -w /Applications ]; then DEST=/Applications; else DEST="$HOME/Applications"; mkdir -p "$DEST"; fi
ok "launchers go to $DEST"

HAS_ENV=0
# Capture first: with pipefail, "open --help | grep -q" fails with SIGPIPE (141)
# when grep exits early, which would wrongly report --env as unsupported.
open_help=$(open --help 2>&1 || true)
case "$open_help" in
    *--env*) HAS_ENV=1; ok "open --env is supported" ;;
    *) warn "open --env not supported, launchers will start Claude directly" ;;
esac

# ---------------------------------------------------------------- mechanism test
say "Testing --user-data-dir with a throwaway profile (a Claude window appears for a few seconds)"
TEST="$(mktemp -d /tmp/claude-profile-test.XXXXXX)"
rmdir "$TEST"  # let Claude create it, so we know it was Claude
TESTCFG="$TEST-config"
cleanup_test() {
    pkill -f -- "--user-data-dir=$TEST" 2>/dev/null || true
    sleep 2
    pkill -9 -f -- "--user-data-dir=$TEST" 2>/dev/null || true
    rm -rf "$TEST" "$TESTCFG"
}
trap cleanup_test EXIT

if [ "$HAS_ENV" = 1 ]; then
    open -n -a "$APP" --env "CLAUDE_CONFIG_DIR=$TESTCFG" --args "--user-data-dir=$TEST"
else
    CLAUDE_CONFIG_DIR="$TESTCFG" nohup "$APP/Contents/MacOS/Claude" "--user-data-dir=$TEST" >/dev/null 2>&1 &
fi

populated=0
for _ in $(seq 1 40); do
    if [ -e "$TEST/Preferences" ] || [ -e "$TEST/Cookies" ] || [ -d "$TEST/Local Storage" ]; then populated=1; break; fi
    sleep 1
done
sleep 4
# awk reads all of ps's output (no early "exit"), so ps never gets SIGPIPE,
# which under pipefail would abort the whole installer with status 141.
testpid=$(ps axo pid=,command= | awk -v t="--user-data-dir=$TEST" 'index($0, t) && !/--type=/ && !/awk/ && !p {p = $1} END {if (p) print p}')

[ "$populated" = 1 ] || die "No isolated profile appeared. This Claude version may no longer honor --user-data-dir. Nothing was installed."
[ -n "$testpid" ] || die "The test instance exited right away (Claude may now allow only one instance). Nothing was installed."
ok "isolated profile works, and a second instance can run next to the first"

envline=$(ps -E -ww -o command= -p "$testpid" 2>/dev/null || true)
case "$envline" in
    *"CLAUDE_CONFIG_DIR=$TESTCFG"*) ok "CLAUDE_CONFIG_DIR reaches the instance" ;;
    *) warn "could not confirm CLAUDE_CONFIG_DIR on the test instance (check later with: ~/.claude-profiles/claude-profile status)" ;;
esac

cleanup_test
trap - EXIT
ok "test instance closed and removed"

# ---------------------------------------------------------------- helper
say "Installing helper into $BASE"
mkdir -p "$BASE"
cp "$HERE/claude-profile" "$BASE/claude-profile"
chmod 755 "$BASE/claude-profile"
printf '%s\n' "${EXTRAS[@]}" > "$BASE/profiles"
touch "$BASE/launchers"
ok "helper installed"

# ---------------------------------------------------------------- launchers
LAUNCHER_TEMPLATE='on run
	set helper to (POSIX path of (path to home folder)) & ".claude-profiles/claude-profile"
	try
		set res to do shell script quoted form of helper & " open __PROFILE__"
	on error errMsg
		display dialog "Claude launcher error:" & return & errMsg buttons {"OK"} default button 1 with icon stop
		return
	end try
	set AppleScript'"'"'s text item delimiters to " "
	set parts to text items of res
	set AppleScript'"'"'s text item delimiters to ""
	set action to item 1 of parts
	if action is "FOCUS" or action is "FOCUS_ENVLOST" then
		try
			tell application "System Events" to set frontmost of (first process whose unix id is ((item 2 of parts) as integer)) to true
		end try
		if action is "FOCUS_ENVLOST" then
			display dialog "This Claude window lost its separate Claude Code folder, probably because Claude updated and restarted itself." & return & return & "Quit this window (Cmd+Q) and open it again from this launcher." buttons {"OK"} default button 1 with icon caution
		end if
	else if action is "WARN_DUP" then
		display dialog "A Claude profile is open twice (" & (text 10 thru -1 of res) & "). Two processes writing one profile can damage it." & return & return & "Quit every Claude window (Cmd+Q in each), then open them again from the launchers." buttons {"OK"} default button 1 with icon caution
	else if action is "ERROR" then
		display dialog res buttons {"OK"} default button 1 with icon stop
	end if
end run'

build_launcher() {
    local name="$1" key="$2" app src tmpd
    app="$DEST/Claude $name.app"
    if [ -e "$app" ]; then
        if grep -qxF "$app" "$BASE/launchers"; then
            rm -rf "$app"
        else
            die "$app already exists and was not made by this script. Rename or remove it, then run again."
        fi
    fi
    tmpd="$(mktemp -d /tmp/claude-launcher.XXXXXX)"
    src="$tmpd/launcher.applescript"
    printf '%s\n' "$LAUNCHER_TEMPLATE" | sed "s/__PROFILE__/$key/" > "$src"
    osacompile -o "$app" "$src"
    rm -rf "$tmpd"
    grep -qxF "$app" "$BASE/launchers" || echo "$app" >> "$BASE/launchers"
    ok "Claude $name.app"
}

say "Building launchers"
build_launcher "$PRIMARY" default
for l in "${EXTRAS[@]}"; do build_launcher "$l" "$l"; done

# Launchers this script made on an earlier run for labels not given now would
# only show "unknown profile", so remove them. Their account data is kept.
nl='
'
current="$nl$DEST/Claude $PRIMARY.app$nl"
for l in "${EXTRAS[@]}"; do current="$current$DEST/Claude $l.app$nl"; done
kept_list="$(mktemp /tmp/claude-launchers.XXXXXX)"
while IFS= read -r app; do
    [ -n "$app" ] || continue
    case "$current" in
        *"$nl$app$nl"*) echo "$app" >> "$kept_list" ;;
        *) if [ -d "$app" ]; then rm -rf "$app"; ok "removed old launcher $app (its account data is kept)"; fi ;;
    esac
done < "$BASE/launchers"
mv "$kept_list" "$BASE/launchers"

# ---------------------------------------------------------------- icons
# Each launcher gets the local Claude icon with a colored badge showing the
# label's first letter. Colors follow label order: primary first, then extras.
# Optional: without Swift (Xcode Command Line Tools) launchers keep the default icon.
ICON_COLORS=(2F6FEB 1A9E5C 7C3AED DB2777 0E9F9F CA8A04 475569)

make_icons() {
    local src="$HERE/tools/launcher-icon.swift" tmpd iconfile base l letter color i=0
    if [ ! -f "$src" ]; then warn "tools/launcher-icon.swift missing, launchers keep the default icon"; return 0; fi
    if ! command -v swiftc >/dev/null; then
        warn "Swift not found (xcode-select --install), launchers keep the default icon"
        return 0
    fi
    tmpd="$(mktemp -d /tmp/claude-launcher-icons.XXXXXX)"
    iconfile=$(defaults read "$APP/Contents/Info.plist" CFBundleIconFile 2>/dev/null || echo electron)
    iconfile="${iconfile%.icns}.icns"
    if ! iconutil -c iconset "$APP/Contents/Resources/$iconfile" -o "$tmpd/claude.iconset" 2>/dev/null; then
        warn "could not read Claude's icon, launchers keep the default icon"
        rm -rf "$tmpd"; return 0
    fi
    base="$tmpd/claude.iconset/icon_512x512@2x.png"
    [ -f "$base" ] || base="$tmpd/claude.iconset/icon_512x512.png"
    if ! swiftc -O "$src" -o "$tmpd/launcher-icon" 2>/dev/null; then
        warn "could not compile the icon helper, launchers keep the default icon"
        rm -rf "$tmpd"; return 0
    fi
    mkdir -p "$BASE/icons"
    for l in "$PRIMARY" "${EXTRAS[@]}"; do
        letter=$(printf '%s' "${l:0:1}" | tr '[:lower:]' '[:upper:]')
        color=${ICON_COLORS[$((i % ${#ICON_COLORS[@]}))]}
        i=$((i + 1))
        if "$tmpd/launcher-icon" "$base" "$letter" "$color" "$DEST/Claude $l.app" "$BASE/icons/$(lower "$l").png" 2>/dev/null; then
            ok "icon '$letter' (#$color) for Claude $l"
        else
            warn "could not set the icon for Claude $l"
        fi
    done
    rm -rf "$tmpd"
}

say "Adding launcher icons (compiles a small Swift helper, takes a few seconds)"
make_icons

# ---------------------------------------------------------------- record
{
    echo "Claude multi-account setup, installed $(date '+%Y-%m-%d %H:%M')"
    echo "Claude Desktop version at install: $VER"
    echo
    echo "$PRIMARY  -> launcher: $DEST/Claude $PRIMARY.app"
    echo "            profile:  $SUPPORT/Claude (default, untouched)"
    echo "            Claude Code folder: ~/.claude (default)"
    for l in "${EXTRAS[@]}"; do
        echo "$l  -> launcher: $DEST/Claude $l.app"
        echo "            profile:  $SUPPORT/Claude-$l"
        echo "            Claude Code folder: ~/.claude-$(lower "$l")"
    done
    echo
    echo "Status:    ~/.claude-profiles/claude-profile status"
    echo "Uninstall: $HERE/install.sh --uninstall"
} > "$BASE/INSTALLED.txt"

# ---------------------------------------------------------------- next steps
echo
say "Done. Now sign in (you do this part):"
echo "  1. Drag the new launchers from $DEST into the Dock."
echo "  2. Quit Claude completely (click its window, Cmd+Q)."
echo "  3. Open 'Claude ${EXTRAS[0]}' from the Dock and sign in with that account."
echo "     Only one Claude may be open while you sign in."
if [ ${#EXTRAS[@]} -gt 1 ]; then
    echo "     Do the same for the other extra accounts, one at a time, quitting the previous one first."
fi
echo "  4. Open 'Claude $PRIMARY'. Your main account is still signed in there."
echo
echo "The first time a launcher brings a window to the front, macOS asks to let it"
echo "control System Events. Click Allow."
echo
echo "Summary saved to ~/.claude-profiles/INSTALLED.txt"
