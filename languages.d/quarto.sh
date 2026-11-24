#!/bin/bash
# Quarto: the installation is readable, never writable (it bundles Deno, Pandoc, Typst and
# Dart Sass). Deno's cache is moved into the cave.
# Not readable: ~/Library/Application Support/quarto, which can hold `quarto publish` account
# tokens, and ~/Library/Caches/quarto. Quarto always uses these on macOS; it can't be pointed
# elsewhere.
# R chunks run through R (see r.sh). Python chunks need a Jupyter kernel, which talks over local
# ports, as does `quarto preview`: start the cave with --localports for those.
# PDF output uses TeX (see tex.sh); Quarto finds TinyTeX at ~/Library/TinyTeX.
# HTML output doesn't render in a cave: Quarto always opens its Sass cache in
# ~/Library/Caches/quarto/sass. That stays blocked on purpose: with write access, a planted link
# there would make your own later HTML renders copy any file on your Mac into their output.
# gfm, pdf and typst renders work, and run all the code, so Claude can check its work with them.
q="$(command -v quarto)" || exit 0
root="$(cd "$(dirname "$(readlink -f "$q")")/.." && pwd -P)"
echo "read $root"
echo "env DENO_DIR=$CAVE_STATE/deno"
