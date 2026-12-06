#!/usr/bin/env bash
# yaki-guardia.sh — privacy and license watchdog for yAkI changes in this public fork.
#
# Looks ONLY at what this branch adds or changes compared with the base
# (default origin/main; set YAKI_BASE to change it), plus files not yet in git.
# Fails when it finds:
#   1. the reserved character's name in any new file (new files are yAkI's own),
#      or in a line this branch adds;
#   2. a personal path under the macOS home folder;
#   3. an e-mail address (only noreply@ addresses are allowed);
#   4. the private project name next to a number (figures must stay private);
#   5. a binary file added or changed under design/ or docs/media/ (reserved art).
# Prints GUARDIA OK when everything is clean. Bash 3.2 compatible (macOS).
#
# The patterns are written with [x] brackets so this script never flags itself.
set -uo pipefail
cd "$(dirname "$0")/.."

BASE="${YAKI_BASE:-origin/main}"
if ! git rev-parse --verify --quiet "$BASE" >/dev/null; then
    echo "GUARDIA ERROR: base $BASE not found (fetch it first)"; exit 2
fi
MB="$(git merge-base HEAD "$BASE")"

CHAR_RE='[Mm][o]chi'
HOME_RE='/User[s]/'
MAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
PRIV_RE='[Ss][h]ippi'

fails=0
flag() { echo "  ✗ $1"; fails=$((fails + 1)); }

# Added files (whole content), modified files (added lines only)
ADDED="$( { git diff --name-only --diff-filter=A "$MB" -- ; git ls-files --others --exclude-standard; } | sort -u )"
MODIFIED="$(git diff --name-only --diff-filter=MR "$MB" -- | sort -u)"

scan_text() {  # $1 = label, then text on stdin
    local label="$1" text
    text="$(cat)"
    [ -z "$text" ] && return 0
    echo "$text" | grep -nE "$CHAR_RE" >/dev/null && flag "$label: reserved character name"
    echo "$text" | grep -nE "$HOME_RE" >/dev/null && flag "$label: personal home path"
    if echo "$text" | grep -oE "$MAIL_RE" | grep -vE '^noreply@' >/dev/null; then
        flag "$label: e-mail address"
    fi
    echo "$text" | grep -E "$PRIV_RE" | grep -E '[0-9]' >/dev/null && flag "$label: private project name with figures"
    return 0
}

is_binary() {  # git numstat shows "-  -" for binary files; `file` covers files not yet in git
    git diff --numstat "$MB" -- "$1" 2>/dev/null | grep -qE '^-[[:space:]]+-' && return 0
    [ -s "$1" ] && [ "$(file -b --mime-encoding "$1" 2>/dev/null)" = "binary" ] && return 0
    return 1
}

count=0
echo "yAkI guardia — base $BASE ($(git rev-parse --short "$MB"))"

for f in $ADDED; do
    count=$((count + 1))
    case "$f" in design/*|docs/media/*) is_binary "$f" && flag "$f: binary in reserved art folder" ;; esac
    [ -f "$f" ] || continue
    grep -Iq . "$f" 2>/dev/null || continue   # skip other binaries (e.g. a PNG) for text checks
    scan_text "$f (new)" < "$f"
done

for f in $MODIFIED; do
    count=$((count + 1))
    case "$f" in design/*|docs/media/*) is_binary "$f" && flag "$f: binary in reserved art folder" ;; esac
    git diff "$MB" -- "$f" | grep -E '^\+[^+]' | sed 's/^+//' | scan_text "$f (added lines)"
done

echo "Files checked: $count"
if [ "$fails" -gt 0 ]; then
    echo "GUARDIA FAIL ($fails problem(s))"
    exit 1
fi
echo "GUARDIA OK"
