<img src="cc.jpg" alt="Claude Cave logo: a small robot in a cave, watching shadows of files on the wall" align="left" width="160">
# Claude Cave

macOS helper tool to run Claude Code sandboxed to the current folder. This is built for working with confidential data, or on devices containing confidential data. The cave lets:

* Claude read and write the project it was started in
* Use the languages and packages installed on your Mac
* Reach the Claude API

***Everything*** else (your home folder, other projects, temp folders, credentials, the rest of the internet) is blocked by the operating system, for every tool Claude uses. This includes:

* Claude's own file tools
* Shell
* Programming languages Claude invokes

## How it works

Claude Cave runs as a thin layer over Anthropic's sandbox runtime ([`srt`](https://github.com/anthropics/sandbox-runtime)). Each project gets a hidden, git-ignored `.cave/` folder holding Claude's memory, transcripts, and any temporary files.Claude in the cave cannot commit to git, or install new packages.

Claude cade mainly exists to prevent **accidental overreach** by limiting which files Claude can touch. It will probably assist, but not prevent data exfiltration based on **prompt injection** (instructions hidden in files or packages Claude reads) or a strategic and malicious agent. Adding paths to `writable` may be required for some frameworks that expect write access outside of the project directory. Settings that trade protection for convenience are marked as such below.

As srt is a beta research preview; accordingly, **it is recommended** to run `cave selftest` after installing, and again after updating `srt` or Claude Code, to ensure the isolation is maintained.

### What's not covered

* Anything in the project folder
* Web search. These are run from Anthropic servers, and are not blocked by the sandbox
* Claude sessions not started through `cave`, e.g. the VS Code extension, the desktop app, `command claude`.
* Code that Claude wrote in the cave that **you** later run outside the protections of the cave.
* Uploads to the websites allowed by the cave. Claude Code needs `api.anthropic.com`, `claude.ai` and `platform.claude.com`. Any program in the cave can send data there using someone else's API key or login, for example after a prompt injection, and the sandbox can't tell your key from theirs.
* Your Claude token. Claude Code signs in with it, so programs in the cave can read it too.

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
* Setup a claude token (`command claude setup-token`)
* Add the `claude` function to `~/.zshrc`
* (Optional)
    * List folders Claude must never reach in `protected` (or put a `.no-claude` file in them)
* Run `cave selftest --claude`.

### Updating

Pull the new version and run `./install.sh` again. This will replaces `cave`, `CLAUDE.md` and the language scripts (unless you have edited them).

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

### Local ports

Access to local ports allows claude to connect to **every** service on the mac. Local port:

* Access is denied by default
* Access cannot be granted in a granular fashion (all or nothing)
* Are used to access:
    * Very useful things!
        * Web servers
        * * R `parallel::makeCluster()` and `future` multisessions
        * Gradle
        * etc
    * Useful and potentially risky things
        * Locally hosted databases
        * Network proxies
        * Other claude code sessions

You can see which ports are running on your system with: `sudo lsof -nP -iTCP -sTCP:LISTEN`


### Security

`cave` refuses to start in:

* Your home folder, or any folder above it (such as `/Users`)
* `/`
* `~/Library`, `~/.config`, `~/.local`, `~/.claude`, `~/.ssh`, `~/.aws` or `~/.gnupg`, or any folder inside them. These hold the cave's own settings, credentials, app data such as keychains and Mail, and programs you run outside the cave. This includes cloud-synced folders: Dropbox, OneDrive and Google Drive (`~/Library/CloudStorage`) and iCloud Drive (`~/Library/Mobile Documents`). Keep projects elsewhere to use a cave.
* A "protected" folder
    * Protect a folder by listing it in `~/.config/cave/protected` or by putting an empty `.no-claude` file in it.
* Any folder inside or above a "protected" folder

### Configuration

All in `~/.config/cave/`.

|             File             |                                         Purpose                                         |
| ---------------------------- | --------------------------------------------------------------------------------------- |
| `protected`                  | Folders a cave must never start in, inside or above                                     |
| `readable`, `writable`       | Extra paths Claude may read, or read and write                                          |
| `allowlist`                  | Extra websites Claude may reach                                                         |
| `env`                        | Names of extra environment variables passed into the cave (everything else is stripped) |
| `CLAUDE.md`, `settings.json` | Instructions and Claude Code settings loaded into the cave on start                     |
| `languages.d/*.sh`           | One file per language                                                                   |
| `token`                      | Your Claude token                                                                       |

Install and run from elsewhere with `CAVE_CONFIG` (config folder), `CAVE_BIN` (where `install.sh` puts `cave`) and `CAVE_CLAUDE_BIN` (which Claude Code to run).


|   Property  |                                                                                                                                                                     Defaults                                                                                                                                                                     |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Read        | Project and system folders (including the `/etc` and `/var` links, homebrew programs (but not settings or databases)), Claude Code, Apple's developer tools, installed languages and their package libraries, Quarto, TeX, fonts (`~/Library/Fonts`, `/Library/Fonts`), XQuartz (`/opt/X11`, for R graphics), `~/.gitconfig` and `~/.config/git` |
| Write       | The project only (plus `~/.dart-tool` if Flutter is installed)                                                                                                                                                                                                                                                                                   |
| Never write | Files that run, or choose what runs, outside the cave, at any depth in the project                                                                                                                                                                                                                                                               |
| Network     | Claude API only                                                                                                                                                                                                                                                                                                                                  |
| Environment | Only a few variables from your shell, plus any listed in `env`.                                                                                                                                                                                                                                                                                  |
| Packages    | Cannot install                                                                                                                                                                                                                                                                                                                                   |

### Tested Languages

Each file in `languages.d/` is a small script that lists what is needed by that language to make it usable, run when the cave starts.
Some features may be disabled. All of this is a tradeoff between security and convenience.
I have strived for conservative defaults.

|         Language        |                                                              Status (macOS)                                                             |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| R                       | Works                                                                                                                                   |
| Python                  | Works                                                                                                                                   |
| Java                    | Works* (builds with dependencies untested)                                                                                              |
| Rust                    | Works* (builds with dependencies untested)                                                                                              |
| Flutter / Dart          | Nope (writes its SDK folder (`bin/cache`) on every run)                                                                                 |
| Quarto                  | Check renders work (`--to gfm`, `pdf`, `typst`) with R chunks. Render HTML, and documents with Python chunks, yourself outside the cave |
| JavaScript (Node, Deno) | Works (`node`, `npm run`). Run `npm install` yourself, outside the cave                                                                 |
| TeX (TinyTeX, MacTeX)   | Works (PDF through Quarto). Install missing LaTeX packages yourself, outside the cave (`tlmgr install`)                                 |
| Jupyter                 | Works with `--localports` (e.g. `jupyter execute`); not through Quarto                                                                  |
| Apple developer tools   | Nope (read only)                                                                                                                        |
| Swift                   | Nope                                                                                                                                    |


## Known issues

* **Cannot build swift packages in the cave.**
* **iOS signing and the Simulator** need the keychain and system services
* `claude doctor` can't run inside a cave. Run it outside.
