#!/bin/bash
# Installs Claude cave
set -e
here="$(cd "$(dirname "$0")" && pwd)"
CFG="${CAVE_CONFIG:-$HOME/.config/cave}"
BIN="${CAVE_BIN:-$HOME/.local/bin}"

mkdir -p "$CFG/languages.d" "$BIN"
chmod 700 "$CFG"
cp "$here/bin/cave" "$BIN/cave"
chmod +x "$BIN/cave"

# Your own lists and settings: installed once, never replaced.
for f in protected readable writable allowlist env instructions settings.json; do
  [ -e "$CFG/$f" ] || cp "$here/defaults/$f" "$CFG/$f"
done

# Files that ship with cave (CLAUDE.md and the language scripts) are replaced by newer versions
# unless you have edited them. $CFG/.installed records the checksum of each file as installed,
# which is how an edit is told apart from an old version. An edited file is kept and the new
# version saved beside it as .new. A file installed before this record existed counts as edited.
# Languages: add new ones; leave ones you've edited or switched off (renamed to .off) alone.
# Switched off means renamed to python.off or python.sh.off, for example.
checksum() { shasum -a 256 "$1" | cut -d' ' -f1; }
record="$CFG/.installed"
[ -f "$record" ] || : > "$record"
newrecord=""
for f in "$here/defaults/CLAUDE.md" "$here"/languages.d/*.sh; do
  case "$f" in
    "$here"/languages.d/*) rel="languages.d/$(basename "$f")" ;;
    *)                     rel="CLAUDE.md" ;;
  esac
  dest="$CFG/$rel"
  new="$(checksum "$f")"
  old="$(awk -v f="$rel" '$2 == f { print $1 }' "$record")"
  off=no
  [ -e "${dest%.sh}.off" ] && off=yes
  [ -e "$dest.off" ] && off=yes
  if [ "$off" = yes ]; then
    [ -n "$old" ] && newrecord="$newrecord$old $rel"$'\n'
  elif [ ! -e "$dest" ]; then
    cp "$f" "$dest"; newrecord="$newrecord$new $rel"$'\n'; echo "  added    $rel"
  elif [ "$(checksum "$dest")" = "$new" ]; then
    newrecord="$newrecord$new $rel"$'\n'
  elif [ "$(checksum "$dest")" = "$old" ]; then
    cp "$f" "$dest"; newrecord="$newrecord$new $rel"$'\n'; echo "  updated  $rel"
  else
    cp "$f" "$dest.new"
    [ -n "$old" ] && newrecord="$newrecord$old $rel"$'\n'
    echo "  KEPT     $rel (edited by you). New version: $dest.new"
    echo "           Compare: diff '$dest' '$dest.new'   Use it: mv '$dest.new' '$dest'"
  fi
done
printf '%s' "$newrecord" > "$record.tmp" && mv "$record.tmp" "$record"

cat <<EOF
Installed: $BIN/cave
Config:    $CFG

Next steps:
1. Install Anthropic's sandbox runtime, if you haven't:
     npm install -g @anthropic-ai/sandbox-runtime
2. Create a long-lived Claude token and save it:
     claude setup-token        (copy the token it prints)
     pbpaste > $CFG/token && chmod 600 $CFG/token
3. Make every 'claude' command run in a cave.
    Add this line to ~/.zshrc, then open a new terminal:
     claude() { cave run "\$@"; }
4. Mark folders Claude must never reach: add them to $CFG/protected,
   or put an empty .no-claude file in them.
5. Check it works:
     cave selftest --claude
EOF
