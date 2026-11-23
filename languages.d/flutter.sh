#!/bin/bash
# Flutter / Dart.
# Flutter writes into its own bin/cache on every run, and that folder also holds programs
# you run outside the cave. So by default it is read-only: Claude can edit Dart code but
# flutter and dart commands fail. To let Claude run them, uncomment the "write" line below.
# That trades protection for convenience: Claude could then replace programs you run outside
# the cave. New projects: create them outside the cave (the sandbox blocks the IDE folders
# `flutter create` writes).
command -v flutter >/dev/null 2>&1 || exit 0
root="$(cd "$(dirname "$(readlink -f "$(command -v flutter)")")/.." && pwd -P)"
echo "read $root"
# echo "write $root/bin/cache"
echo "read ${PUB_CACHE:-$HOME/.pub-cache}"
android="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
[ -d "$android" ] && echo "read $android"
mkdir -p "$HOME/.dart-tool" 2>/dev/null
echo "write $HOME/.dart-tool"
echo "env FLUTTER_SUPPRESS_ANALYTICS=true"
