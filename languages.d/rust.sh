#!/bin/bash
# Rust: toolchain readable; cargo's working folder moved into the cave.
# Untested: builds with dependencies (crates fetched by the user outside the cave).
command -v rustc >/dev/null 2>&1 || exit 0
sysroot="$(rustc --print sysroot 2>/dev/null)"
[ -n "$sysroot" ] && echo "read $sysroot"
[ -d "$HOME/.rustup" ] && echo "read $HOME/.rustup"
# Only the rustup programs: the rest of ~/.cargo is unused here (CARGO_HOME is moved) and can hold a crates.io token.
[ -d "$HOME/.cargo/bin" ] && echo "read $HOME/.cargo/bin"
echo "env CARGO_HOME=$CAVE_STATE/cargo"
