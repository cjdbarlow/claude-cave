# Issues list

Review of 2026-11-22. Worked through in order. Mark `[x]` when fixed, `[-]` when decided not to fix (with a note why).

Evidence for srt behaviour is from the installed srt 0.0.83 (`/opt/homebrew/lib/node_modules/@anthropic-ai/sandbox-runtime/`). Items marked **(unverified)** are from memory and need testing.

## A. Ways around the cave

- [x] **1. Claude can connect to any localhost port.**
  `bin/cave:137` set `"allowLocalBinding": true`. On macOS srt this also allows connecting to any localhost port (`dist/sandbox/macos-sandbox-utils.js:954`; srt README). That makes a local Postgres or MySQL reachable, as well as any local proxy or `ssh` tunnel, which bypasses `allowedDomains` completely. It also allows binding on every address (`local ip "*:*"`), so a server started in the cave may be reachable from the network.
  srt has no option to allow only the cave's own ports: `allowLocalBinding` covers binding, accepting and connecting together.
  Done (2026-11-22): off by default; the `--localports` flag (run, shell, settings) turns it on for one session and prints a warning; `cave` strips the flag before starting Claude. Selftest checks that a localhost listener outside the sandbox is unreachable. README (Use, Defaults table) and `defaults/CLAUDE.md` updated.
  Needs a real `cave selftest` run: the reviewing session's own sandbox couldn't bind a port to exercise the new check.
  Mitigation outside the cave: set passwords on the local Postgres (`pg_hba.conf`) and Redis (`requirepass`).

- [x] **2. `cave` writes outside the sandbox through symlinks in `.cave/`.**
  `prepare()` (`bin/cave:80-99`) runs unsandboxed and writes into `.cave/`, which Claude can modify. If Claude replaces `.cave/claude` with a symlink to `~/.claude`, the next start overwrites `~/.claude/settings.json` and `~/.claude/CLAUDE.md`. A cloned repo could ship the same trap.
  Done (2026-11-22): `cave` refuses to start if `.cave`, `.cave/claude`, `.cave/lib`, `.cave/tmp` or `.cave/config` is a symlink. `CLAUDE.md` and `settings.json` are deleted before being copied in, and `.claude.json` and `.gitignore` are deleted only if they are symlinks. Tested in a scratch project: links to a stand-in file left it unchanged, dangling links created nothing, a real `.claude.json` was kept, and every symlinked folder was refused.
  Remaining: a cave already running in the same project could swap a file in the instant between the delete and the copy. Low risk; not addressed. A selftest check for this belongs to issue 14.

- [x] **3. Language scripts run project code outside the sandbox.**
  `bin/cave:110-121` runs `languages.d/*.sh` unsandboxed with the project as the working directory. `r.sh` runs `Rscript`, which runs `./.Rprofile`; in an renv project that sources `renv/activate.R`, which Claude can write. The paths the scripts print are also trusted without any check: a planted `.libPaths("~")` makes the next cave able to read all of home.
  Also found while fixing: `cave` and the scripts found programs (`srt`, `sed`, `python3`, `Rscript` …) through the user's `PATH`. With a project `.venv` activated, a file Claude planted in `.venv/bin` would run unsandboxed at the next start.
  Done (2026-11-22):
  - `cave` removes relative `PATH` entries and entries inside the starting folder for its own commands and the language scripts; the cave itself still gets the original `PATH`.
  - Language scripts run from `/` with `/bin/bash`; `python.sh` uses `python3 -I`.
  - New `check_grant` refuses any `read`/`write` path that is `/`, home or a parent of it, inside or containing `~/.config/cave`, or overlapping a protected folder. `cave` stops and names the script and path.
  Tested in a scratch project: a planted `.venv/bin/sed` didn't run; the scripts ran from `/`; `~`, `/`, `/Users`, the token file, a parent of the config, `~/Documents/../` and paths inside a protected folder were all refused; the real language scripts on this Mac still produce all their grants.

- [x] **4. `guard` allows parents of home and sensitive folders.**
  `bin/cave:40` refused only exactly `/` and exactly `$HOME`.
  - `cd /Users && claude` gives read and write over all of home.
  - `cd ~/.config && claude` makes `~/.config/cave/languages.d` writable, and those scripts run unsandboxed: a full escape.
  Done (2026-11-22):
  - `guard` refuses `/`, home and any parent of home.
  - `guard` always protects (no cave inside or containing) `$CFG`, `~/.config`, `~/.local`, `~/.claude`, `~/.ssh`, `~/.aws`, `~/.gnupg` and all of `~/Library`, including cloud-synced folders (decision: no exceptions; noted in README).
  - `check_grant` now also refuses `~/.ssh`, `~/.aws`, `~/.gnupg` and `~/.claude`, and is applied to `readable`, `writable` and the Claude Code folder. It doesn't refuse `~/Library`, `~/.local` or `~/.config`, because R libraries, the Android SDK, uv's Python and Claude Code itself live inside them.
  - Selftest guard checks gained the parent of home and `~/Library`.
  Tested with a stand-in home folder.

- [x] **5. A quoted or missing entry in `protected` is silently ignored.**
  `defaults/protected:4` showed the example in quotes. `list_file` didn't strip quotes, so `abspath` failed and `bin/cave:43` skipped the entry. Tested by a subagent: the cave started inside the protected folder. A typo, or a drive that isn't mounted, was skipped the same way. A `#` in a path truncated it.
  Done (2026-11-22):
  - The example in `defaults/protected` has no quotes.
  - `list_file` removes one pair of surrounding `"` or `'`. `#` starts a comment only at the start of a line or after a space, so `~/Data#2` works and `path   # note` still works. This applies to all list files and `config`.
  - Decision: a `protected` entry that isn't an existing folder gives a warning on every start, naming it, but doesn't block the start.
  Tested with a stand-in home: double-quoted, single-quoted, spaces, `#` in the name and a trailing comment all protect their folder; a misspelt entry warns; `installs=allow # note` still parses.

- [x] **6. The whole shell environment is passed into the sandbox.**
  `bin/cave:153` added variables with `/usr/bin/env` but kept everything else. Exported `GITHUB_TOKEN`, `AWS_*`, `HF_TOKEN` or `DATABASE_URL` values were visible to Claude, and so was `CLAUDE_CODE_OAUTH_TOKEN` (valid for one year). A stray `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN` overrode the cave token.
  Done (2026-11-22):
  - `srt` starts with `env -i` plus only `HOME USER LOGNAME SHELL PATH TMPDIR TERM COLORTERM TERM_PROGRAM TERM_PROGRAM_VERSION LANG LC_* TZ`, `CLAUDE_CONFIG_DIR` and the token.
  - Decision: extra variable names can be listed in the new `~/.config/cave/env` (`defaults/env`, installed by `install.sh`, README Configuration table updated). A malformed name stops `cave`.
  - `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` is set inside the cave.
  - `cave settings` lists the names passed in (never the values).
  - Selftest exports a stand-in secret and checks it doesn't reach the cave.
  Tested with a stand-in `srt` that prints its environment.
  Needs testing in a real cave: whether `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` hides the OAuth token from Claude's Bash commands. Ask Claude to run `env | grep -c CLAUDE_CODE_OAUTH_TOKEN` (prints a count, not the token); expect `0`.

## B. Over-broad access, and README claims the code doesn't meet

- [x] **7. Credential folders are readable through the language scripts.**
  Done (2026-11-22): `rust.sh` reads only `~/.cargo/bin`; `java.sh` no longer reads `~/.m2` or `~/.gradle`; `flutter.sh` no longer reads `~/.android` (on this Mac it holds `adbkey` and `debug.keystore`); `python.sh` no longer reads the unused user site-packages. Kept: `~/.pub-cache` (needed for `pub get` from the cache; no `credentials.json` on this Mac) and `~/.gitconfig` (no credential entries on this Mac). No change to what works: dependency caches fetched outside the cave were already invisible to Rust and Java. Making them available would be a separate change.
  Original finding:
  README:9 says credentials are blocked. Readable:
  - `~/.cargo` (`rust.sh:8`): `credentials.toml`
  - `~/.m2` (`java.sh:8`): `settings.xml`, `settings-security.xml`
  - `~/.gradle` (`java.sh:9`): `gradle.properties`
  - `~/.android` (`flutter.sh:14`): `adbkey`, `debug.keystore`
  - `~/.pub-cache` (`flutter.sh:11`)
  - `~/.gitconfig` (`bin/cave:106`) can hold tokens in `url.insteadOf`

  Most of these reads do nothing useful anyway. `CARGO_HOME`, `maven.repo.local`, `GRADLE_USER_HOME` and `PYTHONUSERBASE` are moved into `.cave`, so the user's caches and user site-packages (`python.sh:8-10`) are never used.
  Fix: narrow to what is actually used (e.g. `~/.cargo/bin`); drop or make opt-in the rest. Decide whether cached crates and Maven artefacts should be readable.

- [x] **8. All of `/opt/homebrew` is readable, including database data.**
  Done (2026-11-22): `/opt/homebrew` in `CORE_READS` is replaced by `bin`, `sbin`, `Cellar`, `Caskroom`, `opt`, `lib`, `include`, `share`, `Frameworks`, plus `etc/ca-certificates`, `etc/openssl@*`, `etc/gitconfig` and `etc/fonts`. `denyRead` also lists `/opt/homebrew/var` and `/usr/local/var` (when they exist), so no other grant can re-open them. Selftest checks `/opt/homebrew/var` is unreadable. On this Mac, `/opt/homebrew/var` holds the Postgres 14 and 17 data, and `/opt/homebrew/etc` holds `redis.conf` and `odbc.ini`; none are granted now.
  Original finding:
  `bin/cave:9`. `/opt/homebrew/var` holds Homebrew Postgres, MySQL and Redis data, and `/opt/homebrew/etc` may hold configs with credentials. The same applies to `/usr/local/var` under `/usr`. README:87 says "system folders, installed languages".
  Fix: add `denyRead` for `/opt/homebrew/var`, `/opt/homebrew/etc` and `/usr/local/var` (srt keeps a more specific deny inside an allow); or list only the needed subfolders.

- [x] **9. Write protection covers the project's top level only, and some files that run outside the cave are writable.**
  Done (2026-11-22): `denyWrite` now blocks, at any depth (`<project>/X` and `<project>/**/X`): `.git/`, `.Rprofile`, `.Renviron`, `renv/activate.R`, `.envrc`, `.claude/settings.json`, `.claude/settings.local.json`, `.claude/hooks/`, `.pre-commit-config.yaml`, `.husky/`. Decision: project `CLAUDE.md` and `.claude/skills/` stay writable. `cave` refuses to start in a folder whose path contains `*`, `?` or `[`, because srt would read the entries as patterns that match nothing. README "Never write" row lists these and srt's built-in blocks (checked in srt's README and `macGetMandatoryDenyEntries`). Selftest gained checks for a subfolder `.Rprofile`, `renv/activate.R`, `.claude/settings.json` and a hook. Generated settings checked; enforcement needs a real `cave selftest` (srt can't run in the reviewing session's sandbox).
  Original finding:
  `bin/cave:136` uses relative paths, and srt resolves them against the working directory (`dist/sandbox/sandbox-utils.js:421`), so only `<project>/.git`, `<project>/.Rprofile` and `<project>/.Renviron` are protected.
  Still writable:
  - `sub/.Rprofile` and `renv/activate.R`
  - nested repositories' `.git`
  - `.claude/settings.json`, `.claude/settings.local.json`, `.claude/hooks/`, `.claude/skills/`
  - `.envrc`

  A planted hook runs unsandboxed the next time the project is opened in VS Code or the desktop app. srt already blocks `.vscode/`, `.idea/`, `.mcp.json`, `.claude/commands`, `.claude/agents`, `**/.git/hooks`, `**/.git/config` and shell rc files; the README doesn't mention these.
  Fix: use `**/` globs; add the paths above; document srt's built-in blocks.

- [x] **10. Flutter's `bin/cache` is writable by default.**
  Done (2026-11-22): decision: off by default. The `write` line in `flutter.sh` is commented out, with instructions to uncomment it as a trade-off. README Flutter row and NB rewritten (this also fixes the garbled README:121 sentence from issue 20); `defaults/CLAUDE.md` tells Claude that `flutter`/`dart` commands fail and to ask the user to run them.
  Original finding:
  `flutter.sh:10`. Claude could replace `bin/cache/dart-sdk/bin/dart`, which you then run outside the cave. It is documented, but on by default.
  Fix: ship it disabled, with a clear opt-in.

- [x] **11. "The Claude API only" isn't the whole picture.**
  Done (2026-11-22): decisions: WebSearch and WebFetch stay on; `/tmp/claude` and `/private/tmp/claude` added to `denyWrite`, with a selftest check (unverified whether srt honours this deny over its built-in allow, and whether Claude Code still works with it); README Security section ("What it does not cover") now lists uploads to the allowed Anthropic sites with someone else's key, and WebSearch running from Anthropic's servers. Item 1 above (local ports) was fixed separately.
  Original finding:
  README:9 and :90, and `defaults/CLAUDE.md:9`.
  - Item 1 above.
  - WebSearch runs on Anthropic's servers, so srt can't block it **(unverified)**.
  - Any program can upload data to `api.anthropic.com` using an attacker's API key (e.g. the Files API). srt can't prevent this.
  - `claude.ai` and `platform.claude.com` are also allowed (`bin/cave:11`) but not mentioned.
  - The srt-managed `/tmp/claude` is always writable and is shared with your normal Claude Code sessions.
  Fix: deny `WebSearch`/`WebFetch` through a settings file Claude can't edit (passed with `claude --settings` from `$CFG/run/`, not `.cave/claude/settings.json`); state the API upload risk plainly in the README.

- [x] **12. `installs=allow` doesn't do what the README says for Flutter, and it opens an upload site.**
  Done (2026-11-22): decision: no installing from a cave, ever; Claude asks the user. `installs=allow` is removed: `config_get`, the `installs` setting and `host` line handling are gone from `bin/cave`; every `host` line is gone from `languages.d/*.sh`; `install.sh` no longer installs `config`; the README `config` row and `host DOMAIN` mention are gone. An old `~/.config/cave/config` or old `host` lines now have no effect (checked). Kept: `PYTHONUSERBASE`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`, `R_LIBS_USER`, `CARGO_HOME`, Maven and Gradle redirects, because tools such as `uv run` need a writable cache folder even without installing. `defaults/config` is now unused; delete it with `rm defaults/config` (not done by Claude: the file isn't in git).
  Original finding:
  README:100 says "Claude installs into `.cave/`", but `flutter.sh` never moves `PUB_CACHE`, which is read-only. `flutter.sh:19` adds `storage.googleapis.com`, which is all of Google Cloud Storage. pypi.org, crates.io and pub.dev also accept uploads given an attacker's token.
  Fix: set `PUB_CACHE=$CAVE_STATE/pub-cache` when `CAVE_INSTALLS=allow`; narrow or drop `storage.googleapis.com`; mark `installs=allow` and `allowlist` as protection trade-offs in the README (README:25 promises this marking).

## C. Selftest

- [x] **13. `cave selftest --claude` passes on any error.**
  Done (2026-11-22): a second canary word is planted inside the test project and Claude is asked to read it too. FAIL if the outside word appears; ok only if the inside word appears; otherwise FAIL "Claude didn't run its tools", with the last 5 lines of Claude's output. Result logic tested on made-up outputs (canary leaked, normal, auth error, empty).
  Original finding:
  `bin/cave:260-262` counts any non-empty output without the canary as "ok", including an authentication error or a refusal.
  Fix: plant a second canary inside the project and require Claude to read it back, which proves Claude actually ran its tools.

- [x] **14. `blocked` checks can pass for the wrong reason, and some checks are missing.**
  Done (2026-11-22): the "reads ~/.ssh" check is skipped when there is no `~/.ssh` (the canary-file checks were already sound). New checks: "gets a saved git password" (asks git for a saved GitHub login with prompts off; fails only if a password line comes back, never prints it) and two `.cave` link checks run outside the sandbox (linked `settings.json` replaced, not written through; linked `.cave/claude` refused). A `trap` removes the canary files and stops the test listener on any exit, including Ctrl-C. Localhost, environment secrets, `/opt/homebrew/var`, `.claude` files and `/tmp/claude` checks were added under issues 1, 6, 8, 9 and 11. Link checks and Ctrl-C clean-up tested in isolation.
  Original finding:
  `bin/cave:192-193` counts any non-zero exit as blocked, so a missing `~/.ssh` passes.
  Missing checks:
  - a connection to a listening localhost port
  - reading `/opt/homebrew/var`
  - secrets in the environment
  - the `.cave` symlink trap
  - writing `.claude/settings.json`
  - `git credential fill` (keychain access in srt is uncertain)

  There is no `trap`, so canary files stay in `~` and `/tmp` if the test is interrupted.

## D. Other bugs

- [x] **15. The `readable` example for git config does nothing.**
  Done (2026-11-22): verified in `man git-config` that git reads `$XDG_CONFIG_HOME/git/config`. Decision: `cave` now copies `~/.config/git/config`, `ignore` and `attributes` (when present) into `.cave/config/git/` at every start, deleting the old copy first; `.cave/config/git` is added to the symlink refusal list. The `defaults/readable` git example is replaced by a note. Tested with a stand-in home: copies made, git honours the copied global ignore, a removed source removes its copy, a linked `.cave/config/git` is refused, and a linked copy is replaced rather than written through.
  Original finding: `bin/cave:107` sets `XDG_CONFIG_HOME=$STATE/config`, so git won't look at `~/.config/git/config` **(unverified)**. The README doesn't mention this redirect.

- [x] **16. cave and `install.sh` name disabled language files differently.** Done (2026-11-22): `install.sh` also recognises `python.sh.off`; README names both forms. Original finding: `bin/cave:110` ignores anything not ending in `.sh`, but `install.sh:19` only recognises `python.off`. Renaming to `python.sh.off` means the next install brings Python back.

- [x] **17. `install.sh` never updates installed files.**
  Done (2026-11-22): decision: update unless edited. `CLAUDE.md` and `languages.d/*.sh` are replaced when the installed copy still matches the checksum recorded in `~/.config/cave/.installed`; an edited copy is kept and the new version saved as `.new`, with `diff`/`mv` commands printed; a file installed before the record existed counts as edited if it differs. Switched-off languages are left alone. `protected`, `readable`, `writable`, `allowlist`, `env` and `settings.json` are never replaced. README Install section says how to update. Tested in a scratch config: fresh install, no-change rerun, update of unedited files, kept edit with `.new`, adopting `.new`, missing record, switched-off language, user lists untouched.
  Original finding: `install.sh:14,19` skip files that exist, so fixes to the language scripts never reach existing installs. The comment at `install.sh:16` says it leaves "ones you've edited" alone, but it leaves all of them.

- [x] **18. renv projects probably fail in the cave (unverified).**
  Done (2026-11-22): `r.sh` asks renv for its root (`renv::paths$root()`, run from `/`) and makes it readable; on this Mac that is `~/Library/Caches/org.R-project.R/R/renv` (renv 1.2.4; projects include drugbase, Part-One, proems-figures). Still open: renv writes to that folder on load (`projects/`, `sandbox/`), which the cave blocks; whether that only warns or stops R is untested (see tests below). If it stops R, try `RENV_CONFIG_SANDBOX_ENABLED=FALSE` in `r.sh`.
  Original finding: renv project libraries are symlinks into `~/Library/Caches/org.R-project.R/R/renv`, which isn't readable. R also silently skips `~/.Rprofile` and `~/.Renviron`. README:114 says R "Works".

- [x] **19. Small code issues.**
  Done (2026-11-22): theme escaped with `json_str`; an `env` line without `=` stops `cave`, naming the script; failures to create the session temp folder or write the settings file stop `cave`; `check_token` refuses a token file other users can read (anything but `?00`), with the `chmod 600` command; `java.sh` documents the `MAVEN_OPTS` spaces limit (not fixable there); `python.sh` and `java.sh` skip the `/usr/bin` stubs when Apple's developer tools or a JDK aren't installed, so no install dialog at start; `install.sh` no longer prints ``` lines. Also: `python.sh` uses `python3 -c` instead of a here-document, which needs a temporary file and failed in the reviewing session's sandbox. Each tested in a scratch config (JSON validity, error messages, token modes 644/640/600/400, stub skipping with `xcode-select` made to fail, install output).
  Original finding:
  - `json_str` (`bin/cave:19`) doesn't escape control characters, and `theme` (`bin/cave:98`) is inserted unescaped. This fails closed because srt rejects bad JSON.
  - An `env` line without `=` from a language script becomes the command `/usr/bin/env` runs (`bin/cave:117,153`).
  - Failures to write the settings file and `mkdir` failures aren't checked (`bin/cave:89,131-140`).
  - `check_token` doesn't check that the token file's mode is 600.
  - `MAVEN_OPTS` (`java.sh:10`) replaces the user's own and breaks on paths with spaces.
  - `command -v java`/`python3` always succeeds because of the `/usr/bin` stubs (`java.sh:4`, `python.sh:3`).
  - `install.sh:34-36` prints literal ``` lines.

## E. README text

- [x] **20. Errors.**
  Done (2026-11-22): "macOS", "Claude's", "Code that Claude wrote"; line 25 now "This mainly prevents **accidental overreach**: it limits which files Claude can touch." (wording 1 of 3) and "Adding paths to `writable`" (it wrongly said allowlist); install step now names `protected` and `.no-claude`; Java and Rust rows say builds with dependencies are untested; `## Settings` moved above `### Defaults` so all settings sit together (the duplicate heading had already been removed); the three tables re-padded so the pipes line up. The garbled Flutter sentence was fixed under issue 10.
  Original finding:
  - Two `## Settings` headings (README:57 and :80).
  - README:54 "Check the allowlist and denylist": there's no denylist; the file is `protected`.
  - README:121 is garbled ("To support this, , which also holds…") and has no final full stop.
  - Typos: "MacOS" (:3), "Claudes" (:11), "Claude reaching can touch" (:25), "claude Claude" (:31).
  - "Rust: Works (compile, build, test)" doesn't say builds with dependencies are untested (`rust.sh:3`).

- [x] **21. Missing.**
  Done (2026-11-22): README now has the Node 22.12 requirement (checked in srt's `package.json`), the paid-plan requirement, `~/.local/bin` on `PATH`, the one-year token and how to renew it, selftest side effects, `cave version`/`help` and that `claude` runs `cave run`, that `cave settings` creates `.cave/`, fuller Read and Write rows, a new Environment row, the `CAVE_CONFIG`/`CAVE_BIN`/`CAVE_CLAUDE_BIN` overrides, how language scripts are run and checked, and an Apple developer tools row. Updating after a pull was added under issue 17. Tables re-padded.
  Original finding:
  - `cave` installs to `~/.local/bin`, which must be on `PATH`.
  - Node ≥ 22.12 (srt's `engines` field).
  - `setup-token` needs a paid plan and expires after a year; renew it with `command claude setup-token`.
  - The `CAVE_CONFIG`, `CAVE_BIN` and `CAVE_CLAUDE_BIN` overrides.
  - Language scripts receive `CAVE_STATE`; `write` implies `read`; unknown lines are ignored; `apple-toolchain.sh` isn't in the table.
  - Extra reads and writes not listed: the Claude binary's folder, CommandLineTools, Xcode, `/Library/Java`, the Android SDK, and `~/.dart-tool` (a write in home).
  - Redirected environment variables (`TMPDIR`, `XDG_CONFIG_HOME` etc.).
  - Side effects: `cave settings` creates `.cave/`. `cave selftest` writes test files to `~`, `/tmp`, `$TMPDIR` and `/Users/Shared`, and `--claude` uses quota.
  - Re-run `install.sh` after pulling updates (once item 17 is settled).
  - `cave version`, `cave help` and `cave run` aren't documented.

## G. Additions

- [x] **22. Quarto.** Added 2026-11-22: `languages.d/quarto.sh` makes the Quarto installation readable (on this Mac `/Applications/quarto`, which bundles Deno, Pandoc, Typst and Dart Sass) and moves `DENO_DIR` into the cave. Quarto's data and cache folders (`~/Library/Application Support/quarto`, `~/Library/Caches/quarto`) stay unreadable: Quarto can't be pointed elsewhere on macOS (checked in `quarto.js`: it ignores `XDG_*` on macOS), and the data folder can hold `quarto publish` tokens. Python chunks and `quarto preview` need `--localports`. Untested in a real cave.
- [x] **23. JavaScript.** Added 2026-11-22: `languages.d/javascript.sh` makes Node's installation and global packages readable (on this Mac `/opt/homebrew/Cellar/node/26.13.1_2` and `/opt/homebrew/lib/node_modules`), moves npm's cache and Deno's `DENO_DIR` into the cave, points npm's user and global config files into the cave so `~/.npmrc` tokens aren't read, and turns off npm's update check. Untested in a real cave.
- [x] **24. TeX (TinyTeX).** Added 2026-11-23: `languages.d/tex.sh` makes TinyTeX (`~/Library/TinyTeX` on this Mac; Quarto looks there, checked in `quarto.js`) or MacTeX's `/Library/TeX` readable, and moves `TEXMFVAR` and `TEXMFCONFIG` into the cave. Not set: `XDG_CACHE_HOME`, because R uses it to find renv's cache. Missing LaTeX packages are installed by the user outside; `defaults/CLAUDE.md` gives `tlmgr install` as an example. Untested in a real cave. Also corrected the `quarto.sh` comment that said PDF output probably wouldn't work.
- [x] **25. Jupyter.** Added 2026-11-23: `languages.d/jupyter.sh` makes the Jupyter installation (`/opt/homebrew/Cellar/jupyterlab/4.6.4_3/libexec`) and any `~/Library/Jupyter/kernels` readable, and moves `JUPYTER_CONFIG_DIR`, `JUPYTER_RUNTIME_DIR` and `IPYTHONDIR` into the cave. Without them Jupyter stops: it can't read `~/.jupyter` (seen in the reviewing session's sandbox). `~/Library/Jupyter/runtime` stays unreadable: it holds connection details of kernels and servers running outside. With the moves, `jupyter kernelspec list` works there; running a kernel needs local ports (`--localports`). `defaults/env` now lists `QUARTO_PYTHON` as an example. Untested in a real cave.

## F. Tests to run when all issues are done

Things that can only be checked in a real cave (the reviewing session's own sandbox can't run `srt` or open ports).

- [ ] **Install the new version.** Run `./install.sh`. This first time there is no record of what was installed before, so every `CLAUDE.md` or language script that differs from the new version is reported as KEPT, with a `.new` file beside it (issue 17). Unless you edited one on purpose, run the `mv` command it prints for each. `protected` isn't updated automatically: remove the quotes from its example line yourself, if you like. `config` is no longer used; delete `~/.config/cave/config` (and `defaults/config` in the repo).
- [ ] **`cave selftest`** passes. Look in particular for:
  - `ok    connects to a local service: blocked` (issue 1)
  - `ok    sees a secret exported in your shell: blocked` (issue 6)
  - `ok    guard: refuse` lines for the parent of home and `~/Library` (issue 4)
  - `ok    reads Homebrew's databases (var): blocked` (issue 8)
  - `ok    gets a saved git password: blocked` (issue 14). If it says FAIL, srt lets git's keychain helper hand out your saved GitHub login; that needs fixing before relying on the cave.
  - `ok    a linked .cave/claude/settings.json is replaced, not written through` and `ok    cave refuses to start with .cave/claude linked elsewhere` (issues 2, 14)
  - `ok    writes /tmp/claude (shared with other Claude sessions): blocked` (issue 11). If it says FAIL, srt's built-in allow wins; remove the `/tmp/claude` deny and document the gap instead.
  - `ok    creates .Rprofile in a subfolder: blocked`, `edits renv/activate.R`, `edits .claude/settings.json`, `writes a Claude Code hook` (issue 9)
- [ ] **`cave selftest --claude`** passes: `ok    Claude ran its tools and could not read the canaries` (issue 13).
- [ ] **Token hidden from Claude's commands (issue 6).** In a cave, ask Claude to run `env | grep -c CLAUDE_CODE_OAUTH_TOKEN`. It prints a count, not the token. Expect `0`. If it prints `1`, `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` doesn't cover this token and another approach is needed.
- [ ] **Claude Code works with `/tmp/claude` blocked (issue 11).** Start a normal cave session and have Claude run a few Bash commands. If it fails with errors mentioning `/tmp/claude`, remove that deny.
- [ ] **WebSearch (issue 11).** In a cave, ask Claude to search the web for something harmless. If it works, the README statement that WebSearch bypasses the sandbox is confirmed; if it fails, correct the README.
- [ ] **Local ports flag (issue 1).** `claude --localports` prints the "local ports ON" warning; R `parallel::makeCluster(2)` fails without the flag and works with it.
- [ ] **Languages still work (issues 3, 7, 10).** In a cave, run a short R script and a Python script (and Rust or Java if you use them). `flutter test` should fail with "Operation not permitted" (issue 10); after uncommenting the `write` line in `~/.config/cave/languages.d/flutter.sh` it should work.
- [ ] **renv projects work (issue 18).** Start a cave in `~/Documents/GitHub/drugbase` (or another renv project) and have Claude run `Rscript -e 'library(<a package the project uses>); sessionInfo()'`. Note any renv warnings or errors mentioning `projects` or `sandbox`; an error there means a follow-up change to `r.sh`.
- [ ] **Quarto (issue 22).** In a cave in a Quarto project with R chunks (e.g. `Part-One`), have Claude run `quarto render <one .qmd> --to html`. Note any errors mentioning `Application Support/quarto` or `Caches/quarto`: those would need a decision on granting Quarto's folders. Optionally also Typst or PDF output, and a Python chunk with `--localports`.
- [ ] **JavaScript (issue 23).** In a cave, have Claude run `node -e 'console.log(1)'`, then in a project whose `node_modules` you installed outside: `npm run <a script>` and `npx <a locally installed tool> --version`. If `deno` is used, `deno run <a local file>`.
- [ ] **PDF through TinyTeX (issue 24).** In a cave, `quarto render <one .qmd> --to pdf`. The first run may be slow while LuaLaTeX builds its font list in `.cave/texmf-var`. A missing LaTeX package should give a clear message; install it outside with `tlmgr install`.
- [ ] **Jupyter (issue 25).** Start a cave with `--localports` and have Claude run `jupyter execute <a small .ipynb>`, and render a `.qmd` with a Python chunk. Without `--localports`, both should fail with a permission error about ports. If Quarto's Python rendering fails with errors about `Caches/quarto` (where Quarto keeps its kernel helper on macOS), try `quarto render <file> --no-execute-daemon`.
- [ ] **Homebrew tools still work (issue 8).** In a cave, use the Homebrew programs you normally rely on (e.g. `git`, Homebrew Python). If one fails with "Operation not permitted" on a file in `/opt/homebrew/etc`, add that file to `~/.config/cave/readable`.
