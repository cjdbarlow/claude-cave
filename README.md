# Claude Cave

macOS helper tool to run Claude Code sandboxed to the current folder. This is built for working with confidential data, or on devices containing confidential data. The cave lets:

* Claude read and write the project it was started in
* Use the languages and packages installed on your Mac
* Reach the Claude API

***Everything*** else (your home folder, other projects, temp folders, credentials, the rest of the internet) is blocked by the operating system, for every tool Claude uses. This includes:

* Claude's own file tools
* Shell
* Programming languages Claude invokes

Built for working near confidential data (for example individual patient data) where Claude helps with code but must never read the data.

## How it works

Claude Cave runs as a thin layer over Anthropic's sandbox runtime ([`srt`](https://github.com/anthropics/sandbox-runtime)), which is itself a beta research preview. Accordingly, **it is recommended** to run `cave selftest` after installing, and again after updating `srt` or Claude Code, to ensure the isolation is maintained. `cave selftest` briefly writes test files to your home folder, `/tmp`, your temp folder and `/Users/Shared`, and removes them afterwards. `--claude` also makes one short Claude request.

Each project gets a hidden, git-ignored `.cave/` folder holding Claude's memory, transcripts, and any temporary files.

## Security

This mainly prevents **accidental overreach**: it limits which files Claude can touch. It will probably assist, but not prevent data exfiltration based on **prompt injection** (instructions hidden in files or packages Claude reads) or a strategic and malicious agent. Accordingly, Claude in the cave cannot commit to git, or install new packages. Adding paths to `writable` may be required for some languages that expect write access outside of the project directory. Settings that trade protection for convenience are marked as such below.

What it does not cover:

* Anything inside the project folder. Whatever is there, Claude can read and send to the API.
* Claude sessions not started through `cave`, e.g. the VS Code extension, the desktop app, `command claude`.
* Code that Claude wrote in the cave that **you** later run outside the protections of the cave.
* Uploads to the websites the cave must allow. Claude Code needs `api.anthropic.com`, `claude.ai` and `platform.claude.com`. Any program in the cave can send data there using someone else's API key or login, for example after a prompt injection, and the sandbox can't tell your key from theirs.
* Web search. Claude Code's WebSearch tool runs its searches from Anthropic's servers, not your Mac, so the sandbox can't block it. Anything Claude puts in a search query leaves the cave.

## Setup

### Requirements

* macOS
* Claude Code
* Node 22.12 or later (for `srt`)
* A Claude Pro, Max, Team or Enterprise plan (`claude setup-token` needs one)
* `~/.local/bin` on your `PATH` (`install.sh` puts `cave` there)

### Install

Run the install script:

```bash
./install.sh
```

Then follow the bouncing ball:

* Install `srt`
* Save a Claude token. It lasts a year; to renew it, run `command claude setup-token`, since plain `claude` now starts a cave
* Add the `claude` function to `~/.zshrc`
* List folders Claude must never reach in `protected` (or put a `.no-claude` file in them)
* Run `cave selftest --claude`.

To update, pull the new version and run `./install.sh` again. It replaces `cave`, `CLAUDE.md` and the language scripts, but keeps any of those you have edited, saving the new version beside it as `.new` and printing how to compare the two. Your own lists and `settings.json` are never replaced.

## Use

```bash
cd ~/projects/super-secret-project
claude                 # Claude, sandboxed to this folder (runs cave run)
claude --continue      # any Claude Code option works
claude --localports    # also allow local ports for this session (see below)
cave shell             # start a basic shell in the same sandbox: see what Claude sees
cave settings          # the exact sandbox rules for this folder (creates .cave/)
cave version           # the installed version
cave help              # all commands
command claude         # the normal, unsandboxed Claude (careful)
```

**Local ports trade protection for convenience.** They are off by default, so test servers, R `parallel::makeCluster()` and `future` multisession, Gradle and similar tools fail. `--localports` (with `claude`, `cave run`, `cave shell` or `cave settings`) turns them on for that session only. The sandbox can't limit this to ports the cave opened itself: programs in the cave can then connect to **every** service listening on your Mac, such as a local Postgres or Redis, Zotero, or other Claude Code sessions' network proxies, and a server Claude starts may be reachable from your network. Run `sudo lsof -nP -iTCP -sTCP:LISTEN` to see what is listening.

`cave` refuses to start in:

* Your home folder, or any folder above it (such as `/Users`)
* `/`
* `~/Library`, `~/.config`, `~/.local`, `~/.claude`, `~/.ssh`, `~/.aws` or `~/.gnupg`, or any folder inside them. These hold the cave's own settings, credentials, app data such as keychains and Mail, and programs you run outside the cave. This includes cloud-synced folders: Dropbox, OneDrive and Google Drive (`~/Library/CloudStorage`) and iCloud Drive (`~/Library/Mobile Documents`). Keep projects elsewhere to use a cave.
* A "protected" folder
* Any folder inside or above a "protected" folder

## Settings

* Protect a folder by listing it in `~/.config/cave/protected` or by putting an empty `.no-claude` file in it.

### Defaults

| Property    | Details                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Read        | Project and system folders, Claude Code itself, Apple's developer tools, installed languages and their package libraries (including the renv cache), `~/.gitconfig`, and `~/.config/git` (copied in at each start)                                                                                                                                                                                                                                                                                         |
| Write       | The project only (plus `~/.dart-tool` if Flutter is installed)                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Never write | Files that run, or choose what runs, outside the cave, at any depth in the project: `.git`, `.Rprofile`, `.Renviron`, `renv/activate.R`, `.envrc`, `.claude/settings.json`, `.claude/settings.local.json`, `.claude/hooks/`, `.pre-commit-config.yaml`, `.husky/`. The sandbox also blocks shell startup files (`.zshrc`, `.bashrc` …), `.gitconfig`, `.gitmodules`, `.mcp.json`, `.vscode/`, `.idea/`, `.claude/commands/` and `.claude/agents/`. Project `CLAUDE.md` and `.claude/skills/` stay writable |
| Network     | The Claude API only. No local ports unless started with `--localports`                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Environment | Only a few variables from your shell, plus any listed in `env`. Temp folder, `XDG_CONFIG_HOME` and language caches point into `.cave/`                                                                                                                                                                                                                                                                                                                                                                     |
| Packages    | Cannot install                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
|             |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |

### Configuration

All in `~/.config/cave/`.

| File                         | Purpose                                                                                                          |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `protected`                  | Folders a cave must never start in, inside or above                                                              |
| `readable`, `writable`       | Extra paths Claude may read, or read and write                                                                   |
| `allowlist`                  | Extra websites Claude may reach                                                                                  |
| `env`                        | Names of extra environment variables passed into the cave. All others from your shell are removed                |
| `CLAUDE.md`, `settings.json` | Instructions and Claude Code settings loaded into every cave, fresh each start                                   |
| `languages.d/*.sh`           | One file per language (below). To disable one, rename it to end in `.off` (e.g. `python.off` or `python.sh.off`) |
| `token`                      | Your Claude token                                                                                                |

Install and run from elsewhere with `CAVE_CONFIG` (config folder), `CAVE_BIN` (where `install.sh` puts `cave`) and `CAVE_CLAUDE_BIN` (which Claude Code to run).

### Tested Languages

Each file in `languages.d/` is a small script that prints what its language needs, looked up fresh at every start: `read PATH`, `write PATH` or `env NAME=VALUE`. Add your own the same way. The scripts run outside the sandbox at each start, from `/`. They receive `CAVE_STATE` (the project's `.cave` folder). `write` implies `read`, and other lines are ignored. A path that would expose your home folder, the cave config or a protected folder stops the cave from starting.

| Language                | Status (macOS)                                                                         |
| ----------------------- | -------------------------------------------------------------------------------------- |
| R                       | Works                                                                                  |
| Python                  | Works                                                                                  |
| Java                    | Works (compile, run; builds with dependencies untested)                                |
| Rust                    | Works (compile, build, test; builds with dependencies untested)                        |
| Flutter / Dart          | Edit code only by default; commands need opt-in*                                       |
| Quarto                  | Untested. R chunks should work; Python chunks and `quarto preview` need `--localports` |
| JavaScript (Node, Deno) | Untested. Run `npm install` yourself, outside the cave                                 |
| TeX (TinyTeX, MacTeX)   | Untested. Install missing LaTeX packages yourself, outside the cave (`tlmgr install`)  |
| Jupyter                 | Untested. Kernels need `--localports`                                                  |
| Apple developer tools   | Read only, for linking (see Known issues)                                              |
| Swift                   | Nope                                                                                   |

**NB:** Flutter writes into its own SDK folder (`bin/cache`) every time it runs, and that folder also holds the `flutter` and `dart` programs you run outside the cave. So by default the cave can't write there, and `flutter` and `dart` commands fail inside it: Claude can read and edit Dart code, and you run those commands yourself. To let Claude run them, uncomment the `write` line in `~/.config/cave/languages.d/flutter.sh`. This trades protection for convenience: Claude could then replace programs you later run outside the cave. With it on, `pub get` from the cache, `analyze`, `test` and `format` work. Create new projects outside the cave.

## Known issues

* **Cannot build swift packages in the cave.** Some Apple tools ignore the cave's temp folder and insist on the Mac's own (`/var/folders/.../T`). By default, this is excluded, because other apps, such as R, keep temp files there which could leak data.
* **iOS signing and the Simulator** need the keychain and system services
* `claude doctor` can't run inside a cave. Run it outside.
