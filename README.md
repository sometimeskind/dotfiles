# dotfiles

Personal tooling configuration for Linux and macOS, managed with [GNU Stow](https://www.gnu.org/software/stow/).

## How it works

Each top-level directory is a **Stow package** — a folder whose internal structure mirrors `$HOME`. Running `stow <package>` creates symlinks from `~/` into that package directory.

Example: `zsh/.zshrc` becomes `~/.zshrc` (symlink).

## Makefile

The repo includes a `Makefile` that wraps the verbose `stow --dir=... --target=...` flags:

```bash
make stow              # stow all packages
make stow PKG=zsh      # stow one package
make unstow PKG=zsh    # remove symlinks for one package
make restow            # restow everything (useful after a git pull)
make help              # list all targets
```

All targets accept an optional `PKG=<name>` to act on a single package instead of all of them.

## Brew packages

These are the Homebrew packages assumed by configs in this repo.

| Package | Type | Purpose |
|---|---|---|
| `stow` | formula | required — symlink manager that makes this whole repo work |
| `starship` | formula | shell prompt (`starship/`) |
| `herdr` | formula | agent-aware terminal multiplexer — preferred by `.zshrc` auto-attach when installed |
| `tmux` | formula | terminal multiplexer (`tmux/`) — fallback when herdr is absent |
| `bat` | formula | better `cat` with syntax highlighting (`bat/`) |
| `ghostty` | cask (macOS) | terminal emulator (`ghostty/`) |
| `fzf` | formula | fuzzy finder — Ctrl+R history, Ctrl+T file picker |
| `fd` | formula | faster `find`, used by fzf for file/dir picking |
| `zoxide` | formula | smarter `cd` with frecency tracking (`z`/`zi`) |
| `eza` | formula | better `ls` with icons and git status |
| `1password-cli` | formula | `op` CLI — lazy-loads secrets into shell on start |
| `font-caskaydia-cove-nerd-font` | cask | CaskaydiaCove Nerd Font, used by Ghostty config — Homebrew installs font casks on Linux too (into `~/.local/share/fonts`); the laptop image also ships Cascadia Code NF |

The shell enhancement tools (`fzf`, `fd`, `zoxide`, `eza`) are all optional — `.zshrc` guards each one with `command -v` and degrades gracefully if they are absent.

Also needed for neovim: neovim, rg, lazygit, luarocks, ast-grep, lua

Quick install of everything:

```bash
brew install stow starship herdr tmux bat fzf fd zoxide eza 1password-cli
brew install --cask ghostty font-caskaydia-cove-nerd-font
```

### External (out-of-repo) dependencies

Things referenced by the `claude` package that live outside this repo:

- **Claude Code itself** — installed via the official script, NOT brew (the
  native installer self-updates and works the same on Linux/macOS):

  ```bash
  curl -fsSL https://claude.ai/install.sh | bash
  ```

  It lands in `~/.local/bin/claude`, which `.zshenv` already puts on PATH.
- **`herdr`** — installed via brew (see table above). The `claude/.claude/skills/herdr`
  symlink points at `~/.agents/skills/herdr`, which herdr itself provisions; until it
  exists the symlink dangles (harmless).
- **`moshi-hook`** (`~/.local/bin/moshi-hook`) — machine-local notification helper.
  All hooks that call it are guarded with an existence check, so machines without it
  are unaffected.

## Setup on a new machine

### Linux

```bash
# 1. Install GNU Stow
sudo apt install stow        # Debian/Ubuntu
# sudo pacman -S stow        # Arch
# sudo dnf install stow      # Fedora

# 2. Clone this repo (with submodules — zsh-vim-mode is a submodule)
git clone --recurse-submodules <repo-url> ~/src/dotfiles
cd ~/src/dotfiles

# 3. Install git hooks (runs lint/validation on every commit)
bash scripts/install-hooks.sh

# 4. Stow the packages you want
make stow PKG=zsh
make stow PKG=ghostty
make stow PKG=starship
# ...or all at once:
make stow
```

### Fedora CoreOS (uCore)

Immutable host — layer `zsh` with `rpm-ostree install zsh`, install everything
else with Homebrew-on-Linux, and stow only the headless packages (`zsh`,
`starship`, `bat`, `claude`, `nvim`; skip `tmux` and `ghostty`). The full
bootstrap for the `pilot` box is documented in `homelab/ucore/README.md`.

### Fedora Atomic laptop (niri + Dux Shell)

The laptop runs an immutable Fedora — the custom
[ublue-niri](https://github.com/sometimeskind/ublue-niri) bootc image
(Universal Blue `base-main`, i.e. DE-less; not Bluefin) with the
[niri](https://github.com/niri-wm/niri) compositor and
[Dux Shell](https://duxlabs.dev/docs/dms/overview) (DMS, formerly
DankMaterialShell) as the desktop shell. `niri`, DMS,
`wl-clipboard`/`cliphist` (clipboard widget), and the Ptyxis terminal (dconf-configured, nothing to stow) all come baked into
the OS image, as is the Nautilus file manager (not on Flathub, needs host
gvfs). The other GNOME core apps are Flathub Flatpaks in the Brewfile — the
current GNOME defaults, not their GTK3-era predecessors: Loupe (images, was
eog), Papers (PDF, was Evince), Showtime (video, was Totem), Decibels (audio
files, was Rhythmbox — no library; add Amberol or GNOME Music if one is
wanted), plus the small GNOME utilities (Calculator, Calendar, Clocks,
Weather, Maps, Snapshot, Disk Usage Analyzer, Font Viewer, Nautilus
Previewer) and Fedora Media Writer. The browser is Zen via Flatpak
(`app.zen_browser.zen`, see Brewfile).

A machine rebased from Fedora Silverblue keeps its old `fedora`-remote
Flatpaks, which lag Flathub and are invisible to the Brewfile. `brew bundle`
refuses to install a Flathub copy over one of those, so switch the remote
for the ones kept and drop the rest (Extensions is GNOME-Shell-only, Text
Editor and Characters duplicate DMS's notepad and emoji picker). Uninstall
then install rather than `--reinstall`: Flatpak compares commit timestamps
and refuses a Flathub build older than the Fedora one. App data in
`~/.var/app` survives the uninstall.

```bash
flatpak uninstall -y org.gnome.Extensions org.gnome.TextEditor org.gnome.Characters org.gnome.Contacts org.gnome.Connections org.gnome.Logs
keep=$(flatpak list --app --columns=application,origin | awk '$2=="fedora"{print $1}')
flatpak uninstall -y $keep && flatpak install -y flathub $keep
flatpak uninstall -y --unused && flatpak remote-delete fedora
```

```bash
# 1. Get on the image (from any Fedora Atomic/bootc install), then reboot:
sudo bootc switch ghcr.io/sometimeskind/ublue-niri:latest

# 2. Clone + hooks + brew packages as in the Linux section above.
#    DMS, quickshell, matugen and fonts are already in the image — no
#    installer needed. So are Homebrew's system C toolchain (needed for
#    the gcc post-install and for tap formulae without bottles such as
#    terraform/talosctl) and NVIDIA's GeForce NOW Flatpak remote.

# 3. Generate the DMS include files (gitignored machine state). Per-file
#    subcommands only — bare `dms setup` overwrites config.kdl through the
#    stow symlink. The running shell pre-creates some of them (colors.kdl
#    regenerates from the wallpaper at runtime) and dms refuses to
#    overwrite a non-empty file, so only generate what's missing:
export DMS_PRIVESC=sudo  # skip the sudo/run0 chooser prompt
for f in colors layout alttab binds; do
  [ -s ~/.config/niri/dms/$f.kdl ] || dms setup $f
done

# 4. Stow. Logging in at all starts niri (greetd's only session), which
#    drops a default config.kdl; zsh's first run may drop a .zshrc. Both
#    block stow — remove them first:
rm -f ~/.config/niri/config.kdl ~/.zshrc
make stow PKG=niri

# 5. DMS settings. DMS's first launch also creates ~/.config/dms;
#    remove it so the tracked directory folds into a single symlink (DMS saves
#    settings.json atomically, temp file + rename, so a file-level symlink
#    would be replaced by a plain file on the first change):
rm -rf ~/.config/dms
make stow PKG=dms
```

DMS shell keybinds (spotlight, lock, notification center, audio/brightness
keys) live in the generated `dms/binds.kdl`; `niri/.config/niri/config.kdl`
only defines compositor and app binds. If niri ever reports a duplicate bind
between the two, the generated file wins — remove ours.

The capture binds (`Shift+Print` region → swappy, `Mod+Print` QR → clipboard,
`Mod+Shift+Print` OCR → clipboard) use `grim`/`slurp`/`swappy`/`zbar`/
`tesseract` from the OS image, not the Brewfile.

DMS settings themselves live in `~/.config/dms/settings.json`, tracked by
the `dms` package. Change them in the DMS settings UI or by hand
(DMS watches the file and hot-reloads it), then commit the diff; the file only
holds values that differ from defaults. The other files DMS writes in that
directory (browser theme CSS, first-launch markers) are gitignored, and the
niri includes under `~/.config/niri/dms/` are regenerated from it.

Before Dux Shell 2.0 the directory was `~/.config/DankMaterialShell`. On
first run 2.x moves it to `~/.config/dms` and leaves a symlink at the old
path; for a stow-folded directory it only adds `~/.config/dms ->
DankMaterialShell`. A machine stowed before the rename needs a one-time
re-stow:

```bash
systemctl --user stop dms   # it rewrites settings.json while running
cd ~/src/dotfiles
# commit any settings.json changes first; the pull renames the file:
git status --short dms/
make unstow PKG=dms      # before pulling, while stow still owns the old link
git pull
rm ~/.config/dms         # the upstream migration symlink; fails if it's a real dir
# derived files (theme CSS, markers) are gitignored, so git left them behind:
find dms/.config/DankMaterialShell -mindepth 1 -maxdepth 1 -exec mv -n {} dms/.config/dms/ \;
rmdir dms/.config/DankMaterialShell
make stow PKG=dms
systemctl --user start dms
dms-greeter sync         # the greeter's read access was on the old dir
```

The Secret Service is oo7-daemon (from the image), where 1Password keeps the
token that spares it a YubiKey prompt on every unlock. Boot auto-login types
no password, so the `oo7` package's `oo7-tpm-unlock` seals a random keyring
password to the TPM as a systemd user credential, and oo7 opens the keyring
with it at startup. Run it once per machine after stowing `oo7`; it starts a
fresh keyring and moves the old files to `~/.local/share/keyrings/pre-tpm-*/`:

```bash
make stow PKG=oo7
oo7-tpm-unlock
```

### macOS

```bash
# 1. Install Homebrew (if not already installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Install GNU Stow
brew install stow

# 3. Clone this repo (with submodules — zsh-vim-mode is a submodule)
git clone --recurse-submodules <repo-url> ~/src/dotfiles
cd ~/src/dotfiles

# 4. Install git hooks
bash scripts/install-hooks.sh

# 5. Stow the packages you want
make stow PKG=zsh
make stow PKG=starship
# ...or all at once:
make stow
```

### Agent packages (`agents`, `claude`, `gemini`)

Shared global agent instructions and skills live once in the `agents` package (`agents/.agents/AGENTS.md` and `agents/.agents/skills/`). Harness packages (`claude`, `gemini`) symlink to `agents/` with relative intra-repo paths and hold only harness-specific settings and hooks (`claude/.claude/settings.json`, `gemini/.gemini/config/hooks.json`). Create `~/.agents/skills` and `~/.gemini/config` before stowing so Stow does not fold runtime state (such as `herdr`'s skill or Antigravity auth/MCP config) into the checkout:

```bash
mkdir -p ~/.agents/skills ~/.gemini/config
make stow PKG=agents
make stow PKG=claude
make stow PKG=gemini
```

### Claude Code plugins

After stowing the `claude` package, install these plugins from within Claude Code:

```
/plugin install superpowers
/plugin install context7
/plugin install commit-commands
/plugin install security-guidance
/plugin install claude-md-management
/plugin install pr-review-toolkit
/plugin install claude-code-setup
/plugin install explanatory-output-style
/plugin install plugin-dev
/plugin install greptile
/plugin install hookify
/plugin install skill-creator
/plugin install learning-output-style
```

The `claude` package tracks `settings.json`. The plugin cache and install manifest are machine-local and not tracked.

> **Note:** Configs are portable across machines — no post-stow edits needed:
>
> - `zsh/.zshenv` — detects both Homebrew prefixes (`/opt/homebrew` on macOS, `/home/linuxbrew/.linuxbrew` on Linux) automatically.
> - `claude/.claude/settings.json` — hook script paths are `$HOME`-relative; the `moshi-hook` calls resolve via PATH (`~/.local/bin` on pilot, `/usr/bin` on the laptop image) and no-op on machines without it. Note `moshi-hook install` would rewrite them machine-specific (and replace the stow symlink with a plain file) — don't run it; its `status` marking the hooks "stale" over this guard is cosmetic.
> - `ghostty`, `starship` — work everywhere as-is.

If a target file already exists (e.g. `~/.zshrc`), Stow will refuse to overwrite it. Back it up first:

```bash
mv ~/.zshrc ~/.zshrc.bak
stow zsh
```

## Adding a new config file

```bash
# Move the real file into the repo under the right package
mkdir -p ~/src/dotfiles/<package>/path/to/
mv ~/path/to/file ~/src/dotfiles/<package>/path/to/file

# Re-stow to create the symlink
make stow PKG=<package>

# Commit
git add <package>/
git commit -m "feat: add <package> config"
```

## Removing a package

```bash
make unstow PKG=<package>    # removes symlinks, leaves real files untouched
```

## Package layout

```
dotfiles/
├── bash/
│   └── .bashrc
├── git/
│   └── .gitconfig
├── zsh/
│   └── .zshrc
└── ...
```

Add new packages following the same pattern.

## Secrets

Never put secrets in dotfiles. Use the [1Password CLI](https://developer.1password.com/docs/cli/) (`op`) to inject secrets at runtime instead of storing them in plaintext files.

```bash
# Fetch a secret inline
export GITHUB_TOKEN=$(op read "op://Private/GitHub PAT/credential")

# Or use op run to inject secrets into a process environment
op run --env-file=.env.tpl -- some-command
```

`.zshrc` loads secrets from 1Password automatically on shell start (requires `op` to be installed and signed in). Avoid using `~/.secrets` for new machines.

### 1Password-first setup (desktop machines)

The goal is that no long-lived credential lives on disk:

- **CLI auth**: install the 1Password desktop app and enable
  Settings → Developer → *Integrate with 1Password CLI*. `op` then authorizes
  via the app (biometric/system auth) — no service-account token file needed.
- **SSH keys**: enable Settings → Developer → *Use the SSH agent* and keep keys
  in 1Password. `.zshrc` points `SSH_AUTH_SOCK` at the agent socket
  automatically when it exists (skipped inside SSH sessions so forwarding
  still works). No `~/.ssh/id_*` files.
- **Inbound SSH**: no private keys on disk means nothing to copy — sshd only
  needs public keys, and GitHub already has them (no `ssh-import-id` in
  Homebrew, so plain curl):

  ```bash
  sudo systemctl enable --now sshd
  mkdir -p ~/.ssh && chmod 700 ~/.ssh && touch ~/.ssh/authorized_keys
  # idempotent; re-run after adding a key to GitHub
  sort -u -o ~/.ssh/authorized_keys ~/.ssh/authorized_keys <(curl -s https://github.com/sometimeskind.keys)
  ```

  Creating `~/.ssh` before `make stow PKG=ssh` also keeps Stow from folding
  all of `~/.ssh` (and future `known_hosts`/`authorized_keys`) into the repo
  as a directory symlink.
- **Break-glass key**: everything above depends on 1Password being
  available, so keep one hardware-bound fallback key on a YubiKey — a
  1Password lockout then never means an SSH lockout. Generated on and never
  leaves the YubiKey; needs OpenSSH ≥ 8.2 on both ends, touch + PIN to use
  (`verify-required` matters: without it, anyone holding the stick can load
  a resident key with `ssh-keygen -K`):

  ```bash
  ssh-keygen -t ed25519-sk -O resident -O verify-required -C yubikey-breakglass
  ```

  Add the `.pub` to GitHub and the inbound-SSH import above authorizes it
  everywhere. The local `id_ed25519_sk` file is only a handle, not a secret
  — a resident key regenerates it on any machine with `ssh-keygen -K`, so
  there is nothing to back up or sync.
- **GitHub**: the token lives in gh's own `hosts.yml`, but on tmpfs:
  `~/.config/gh/hosts.yml` is a symlink to `$XDG_RUNTIME_DIR/gh/hosts.yml`,
  filled from 1Password by `~/.local/bin/gh-token-fill` (`1password`
  package). Every pane, including one opened over mosh while the screen is
  locked, and git (via `gh auth git-credential`) read it, and it is gone at
  logout or reboot. A user timer fills it within a minute of an unlock (one
  1Password prompt per unlock, none once filled); `.zshrc` also fills it on the
  first command as a fallback. `GH_TOKEN` stays unset, since it overrides
  `hosts.yml`. Don't use `gh auth login`/`switch`/`logout`: they may replace
  the symlink with a regular file on disk (with auto-login, nothing unlocks
  a keyring either). After rotating the PAT, run `gh-token-fill --force`.
  `gh pr view` fails with this PAT ("Resource not accessible by personal
  access token": it always asks for check runs, and a fine-grained PAT can't
  be granted Checks), so use `gh prv`, an extension in the same package that
  reads the rest and takes CI from the Actions API.
  Setup, once per machine:

  ```bash
  mkdir -p ~/.config/systemd/user ~/.config/gh ~/.local/share/gh/extensions  # keeps Stow from folding them
  make stow PKG=1password
  systemctl --user daemon-reload
  systemctl --user enable --now gh-token-fill.timer
  gh auth setup-git   # git uses gh's token for HTTPS remotes
  ```
- **pilot from a remote shell**: the 1Password agent is off over mosh, so
  `scp` to pilot would fail. `~/.local/bin/pilot-key-fill` (`1password`
  package) copies a dedicated key, `op://Personal/pilot sftp key`, to
  `$XDG_RUNTIME_DIR/ssh/pilot-sftp`. It runs from the same unit, right after
  `gh-token-fill`, so it usually needs no prompt of its own, and the key is
  gone at logout or reboot. `~/.ssh/config` offers the key to `pilot`; pilot
  accepts it for sftp only (`ucore/pilot-bootstrap.sh` in homelab), so `scp`
  and `sftp` work and `ssh pilot` from a remote shell is refused. At the desk
  the agent key is offered first, so `ssh pilot` works there as before. To
  create or rotate the key (the public key goes into the bootstrap; re-run
  that step on pilot):

  ```bash
  op item create --vault Personal --category 'SSH Key' --title 'pilot sftp key' --ssh-generate-key ed25519 --tags homelab
  op read 'op://Personal/pilot sftp key/public key'
  pilot-key-fill --force
  ```
- **Other CLIs**: use [op shell plugins](https://developer.1password.com/docs/cli/shell-plugins/)
  (`op plugin init <tool>`) — `.zshrc` sources `~/.config/op/plugins.sh` when
  present. The plugins file only contains aliases, no secrets, and stays
  machine-local.

Headless boxes (no desktop app, so no biometric unlock) fall back to a scoped
read-only **service account** token at `~/.config/op/service-account-token`
(0600, placed by hand) — see the comment in `.zshrc`.

**Away from the desk (SSH/mosh, e.g. Moshi from a phone)** nothing may use
the desktop app: its approval prompt would land on the workstation's locked
screen and hang the command. `~/.local/bin/op-prompt-ok` (`1password`
package) decides, per call, whether a prompt can be answered: the agent socket
exists, the shell is not itself an SSH session (`SSH_CONNECTION`, which
mosh-server inherits), and the physical seat's session is ours and unlocked
(DMS reports its lock screen to logind as `LockedHint`). The lock check is
what covers multiplexer panes started at login and later attached remotely —
their environment looks local. When it fails:

- `~/.ssh/config` doesn't use the 1Password agent, and ignores an inherited
  `SSH_AUTH_SOCK` pointing at it. Outbound ssh uses a forwarded agent
  (`ssh -A` — approvals then appear on the device in your hand) or none. Git
  needs no agent as long as GitHub remotes are HTTPS, with the token from
  gh's tmpfs `hosts.yml` (above). An SSH remote (`git@github.com:…`) fails
  there with `Permission denied (publickey)`; list them with
  `for d in ~/src/*/.git; do git -C "${d%/.git}" remote get-url origin; done | grep '^git@'`
  and switch each with `git remote set-url origin https://github.com/<owner>/<repo>.git`.
- `gh-token-fill` reads the token with the service-account token if
  `~/.config/op/service-account-token` exists (on a desktop machine, only for
  that read — it is not exported), otherwise leaves it to the next unlock or
  command. Once it is filled, no `op` call is needed. op shell plugin wrappers
  run the bare CLI instead.

The `1password` package must be stowed wherever `ssh` is: without
`op-prompt-ok`, ssh on a desktop machine never uses the 1Password agent.

## Updating

```bash
cd ~/src/dotfiles
git pull
make restow    # re-stow to pick up any new symlinks
```
