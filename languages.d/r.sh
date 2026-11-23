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
