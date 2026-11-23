#!/bin/bash
# Jupyter, for notebooks and Quarto's Python chunks. The installation is readable, never writable;
# Jupyter's config, runtime and IPython folders are moved into the cave (Jupyter stops if it
# can't use them).
# Not readable: ~/.jupyter (your Jupyter config, which can hold a server password) and
# ~/Library/Jupyter/runtime, which holds the connection details and tokens of Jupyter servers
# and kernels running outside the cave. With --localports, a cave could otherwise connect to
# one of those and run code outside the sandbox.
# Kernels talk to Jupyter over local ports: start the cave with --localports to run them.
# Quarto picks its Python from QUARTO_PYTHON if you set one: list QUARTO_PYTHON in
# ~/.config/cave/env so the cave keeps it.
j="$(command -v jupyter)" || exit 0
echo "read $(cd "$(dirname "$(readlink -f "$j")")/.." && pwd -P)"
# Kernels you registered yourself (e.g. for a project's virtual environment or for R).
[ -d "$HOME/Library/Jupyter/kernels" ] && echo "read $HOME/Library/Jupyter/kernels"
echo "env JUPYTER_CONFIG_DIR=$CAVE_STATE/jupyter/config"
echo "env JUPYTER_RUNTIME_DIR=$CAVE_STATE/jupyter/runtime"
echo "env IPYTHONDIR=$CAVE_STATE/ipython"
