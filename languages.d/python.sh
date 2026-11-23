#!/bin/bash
# Python: the installation is readable, never writable. User packages go into the cave
# (PYTHONUSERBASE), so the ones in your own user site-packages aren't used.
py="$(command -v python3)" || exit 0
# /usr/bin/python3 is a stub until Apple's developer tools are installed: running it would
# open an "install developer tools" dialog at every cave start.
if [ "$py" = /usr/bin/python3 ] && ! xcode-select -p >/dev/null 2>&1; then exit 0; fi
python3 -I -c 'import sys
for p in {sys.base_prefix, sys.prefix}:
    print("read", p)' 2>/dev/null
echo "env PYTHONUSERBASE=$CAVE_STATE/python"
echo "env PIP_CACHE_DIR=$CAVE_STATE/cache/pip"
echo "env UV_CACHE_DIR=$CAVE_STATE/cache/uv"
