#!/bin/bash
# Apple developer tools (Xcode or Command Line Tools). Needed for linking (e.g. Rust) and Swift.
# Known limit: Swift package builds and xcodebuild do not work in a cave yet (see README).
command -v xcode-select >/dev/null 2>&1 || exit 0
dev="$(xcode-select -p 2>/dev/null)" || exit 0
case "$dev" in
  /Applications/*.app/*) echo "read ${dev%%.app/*}.app" ;;
  ?*) echo "read $dev" ;;
esac
[ -f /Library/Preferences/com.apple.dt.Xcode.plist ] && echo "read /Library/Preferences/com.apple.dt.Xcode.plist"
echo "env DEVELOPER_DIR=$dev"
echo "env CLANG_MODULE_CACHE_PATH=$CAVE_STATE/clang"
