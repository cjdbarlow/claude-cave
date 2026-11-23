#!/bin/bash
# JavaScript: Node (with npm and npx) and Deno. The installations and global packages are
# readable, never writable; npm's and Deno's caches are moved into the cave.
# npm doesn't read your ~/.npmrc, which can hold registry tokens.
# Installing is blocked as everywhere else: run npm install / npm ci yourself, outside the cave.
if command -v node >/dev/null 2>&1; then
  exe="$(node -p 'process.execPath' 2>/dev/null)"
  [ -n "$exe" ] && echo "read $(cd "$(dirname "$exe")/.." && pwd -P)"
  global="$(npm root -g 2>/dev/null)"
  [ -d "$global" ] && echo "read $global"
  echo "env npm_config_cache=$CAVE_STATE/npm"
  echo "env npm_config_userconfig=$CAVE_STATE/npmrc"
  echo "env npm_config_globalconfig=$CAVE_STATE/npmrc-global"
  echo "env npm_config_update_notifier=false"
fi
command -v deno >/dev/null 2>&1 && echo "env DENO_DIR=$CAVE_STATE/deno"
