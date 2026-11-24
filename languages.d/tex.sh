#!/bin/bash
# TeX, for PDF output (TinyTeX, or MacTeX's TeX Live): readable, never writable. TeX's own working
# files (font caches, generated formats) go into the cave.
# Missing LaTeX packages can't be installed from the cave (tlmgr needs the network). Quarto says
# which one is missing; install it yourself outside the cave with `tlmgr install <package>` (or
# tinytex::tlmgr_install("<package>") in R).
# Not set: XDG_CACHE_HOME, which XeLaTeX's font lookup would use, because R uses it too and would
# then look for renv's cache in the wrong place. XeLaTeX may warn about its font cache instead.
tinytex="$HOME/Library/TinyTeX"
[ -d "$tinytex" ] || [ -d /Library/TeX ] || exit 0
[ -d "$tinytex" ] && echo "read $(cd "$tinytex" && pwd -P)"
# MacTeX keeps TeX Live in /usr/local/texlive (readable with /usr) and its links in /Library/TeX.
[ -d /Library/TeX ] && echo "read /Library/TeX"
# LuaLaTeX scans the font folders whenever it builds its font list, and stops with a fatal error
# if it can't read one (seen in a real cave). They hold fonts, not data.
for d in "$HOME/Library/Fonts" /Library/Fonts; do [ -d "$d" ] && echo "read $d"; done
echo "env TEXMFVAR=$CAVE_STATE/texmf-var"
echo "env TEXMFCONFIG=$CAVE_STATE/texmf-config"
