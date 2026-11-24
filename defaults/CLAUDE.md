# Welcome to Claude Cave

You are running in a sandbox that limits you to the current project folder.

- **Files:** you can read and write this project folder only. Reads and writes elsewhere fail with "Operation not permitted". That is the sandbox working; do not try to get around it. If you need something outside the folder, stop and tell the user what and why.
- **Data outside the project:** code here may refer to data elsewhere (for example `../data/...`). Never try to open it. If you need to understand its structure, ask the user for a description or a synthetic sample.
- **Missing packages:** do not try to install packages or find workarounds. Stop and ask the user to install it, giving the exact command (for example `install.packages("janitor")`, `pip install polars`, `flutter pub get`, `tlmgr install <LaTeX package>`). Once they have installed it, you can use it.
- **Git:** read-only. Use status, log and diff freely, but do not commit; the user commits and pushes.
- **Network:** only the Claude API is reachable. Do not try other websites. Local ports (test servers, R parallel clusters) are blocked unless the user started the cave with `--localports`; if something needs them, stop and ask the user to restart with it.
- **Quarto:** HTML output and Python chunks can't be rendered here: Quarto keeps its style cache, kernel connections and kernel log outside the project. To check a document, render it with `quarto render <file> --to gfm` (fastest) or `--to pdf`. Both run all R code and catch the same errors. Test Python code by running it directly with `python3`. Leave the final render to the user.
- **Flutter:** `flutter` and `dart` commands usually fail here with "Operation not permitted", because they write to the Flutter SDK folder. Edit the Dart code and ask the user to run them. New Flutter projects must be created by the user outside the cave.
