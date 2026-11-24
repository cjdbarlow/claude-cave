#!/bin/bash
# R: the R installation and all package libraries are readable, never writable.
command -v Rscript >/dev/null 2>&1 || exit 0
rhome="$(Rscript -e 'cat(R.home())' 2>/dev/null)"
case "$rhome" in
  /Library/Frameworks/R.framework/*) echo "read /Library/Frameworks/R.framework" ;;
  ?*) echo "read $rhome" ;;
esac
userlibs=""
while IFS= read -r p; do
  [ -n "$p" ] || continue
  echo "read $p"
  case "$p" in "$HOME"/*) userlibs="$userlibs:$p" ;; esac
done < <(Rscript -e 'cat(.libPaths(), sep="\n")' 2>/dev/null)
echo "env R_LIBS_USER=$CAVE_STATE/lib$userlibs"
# renv projects keep their packages as links into renv's shared cache, so that is readable too.
renvroot="$(Rscript -e 'if (requireNamespace("renv", quietly = TRUE)) cat(renv::paths$root())' 2>/dev/null)"
[ -n "$renvroot" ] && echo "read $renvroot"
# renv locks and rebuilds its "sandbox" of R's system library at every start, in that read-only
# cache; its lock code retries forever if it can't write there, so R hangs. Build it in the cave.
echo "env RENV_PATHS_SANDBOX=$CAVE_STATE/renv-sandbox"
# renv's lock watchdog needs a local port; without --localports it tries 2000 ports first, which
# adds about 15 seconds to every R start. renv still clears abandoned locks without it.
echo "env RENV_WATCHDOG_ENABLED=FALSE"
# R's Cairo graphics (svg(), png(type = "cairo"), SVG figures in Quarto's Typst output) load
# libraries from XQuartz in /opt/X11. Program libraries, not data.
[ -d /opt/X11 ] && echo "read /opt/X11"
