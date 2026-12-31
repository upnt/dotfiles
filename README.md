# dotfiles

[![CodeQL](https://github.com/upnt/dotfiles/actions/workflows/github-code-scanning/codeql/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/github-code-scanning/codeql)
[![CI](https://github.com/upnt/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/ci.yml)

Packages are managed per OS (Nix / winget), and config files are placed by chezmoi.
The rules behind the layout and the planned editor and container setup are in [DESIGN.md](DESIGN.md).

## Layout

| Path | Role |
|---|---|
| `flake.nix`, `packages/common.nix`, `packages/fonts.nix` | Common CLI tools and fonts for Unix-like systems (Nix) |
| `packages/tm/` | `tm`: pick a ghq repository with fzf and open its tmux session (`prefix + g` in tmux). Built with shellcheck |
| `packages/shell-plugins.nix` | zsh / tmux plugins and alacritty themes, pinned by `flake.lock` and referenced from the config files |
| `packages/unfree.nix` | The unfree packages allowed by name (for `nix profile` and NixOS) |
| `nixos/modules/` | NixOS settings shared by all hosts (`base.nix`) and by desktops (`desktop.nix`) |
| `nixos/hosts/<hostname>/` | Per-machine NixOS settings: generated `hardware-configuration.nix` and a few lines (boot loader, keyboard layout, `stateVersion`). The host list itself, with each host's user, is `hosts` in `flake.nix` |
| `packages/debian-gui.txt` | GUI applications for Debian family (apt) |
| `packages/windows.winget` | Packages for Windows (`winget configure`) |
| `home/` | Config files placed by chezmoi (no scripts: chezmoi does not install packages) |
| `packages/editor/` | The editor layer: Neovim with the tools it uses itself (git, fzf, ripgrep, fd, tree-sitter, a C compiler), appended to its `PATH` only |
| `nvim/` | The Neovim config (`init.lua`) and its plugin lock (`nvim-pack-lock.json`). `~/.config/nvim` links here |

`nix fmt` formats the Nix files. `nix flake check` checks their format, runs shellcheck on the shell config files and builds every NixOS host.

## Support

| OS | CLI | GUI |
|---|---|---|
| NixOS | Nix | Nix |
| Debian / Ubuntu | Nix | apt (Debian 13 / Ubuntu 26.04 or later) |
| Other Linux distributions | Nix | — |
| macOS | Nix | not yet configured (nix-darwin) |
| Windows | winget | winget |

## Setup

The setup is split into layers. Each layer is applied by its own explicit command;
chezmoi only places config files.

| Layer | Contents | How | When |
|---|---|---|---|
| System | OS settings, system-wide apps, Nix itself, login shell | NixOS / `winget configure` / the one-time commands below (needs sudo or UAC) | Once per machine (then on each update, see below) |
| User packages | CLI tools and plugins (`packages/*.nix`) on non-NixOS | `nix profile` (no sudo) | When `flake.lock` or `packages/` changes |
| Config files | `home/` | `chezmoi` (no sudo) | Any time |

### New machine

#### NixOS

Create your user in the installer (any name). git is not installed by default, so clone with a
temporary shell. If the machine is not in `flake.nix` yet, add it first with a unique hostname.

```bash
nix-shell -p git --run "git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi"
cd ~/.local/share/chezmoi

# Only for a new machine: copy the generated hardware config and a host file
mkdir nixos/hosts/<hostname>
cp /etc/nixos/hardware-configuration.nix nixos/hosts/<hostname>/
cp nixos/hosts/workstation/default.nix nixos/hosts/<hostname>/
# then edit keyboard layout and stateVersion (see /etc/nixos/configuration.nix),
# and add `<hostname>.user = { name = "<user>"; fullName = "..."; };` to `hosts` in flake.nix
git add nixos/hosts/<hostname>

nixos-rebuild switch --sudo --flake .#<hostname> --option experimental-features "nix-command flakes"
chezmoi init --apply
gh auth login   # git uses gh for GitHub credentials (.gitconfig)
```

Commit and push the new host. Machines are never updated automatically: see [Updates](#updates).

#### Other Linux

```bash
# System (once). Other distributions: install curl, git, xz and zsh with their package manager.
sudo apt-get install -y curl git xz-utils zsh
sudo chsh -s /usr/bin/zsh "$USER"
sh <(curl -fsSL https://nixos.org/nix/install) --daemon   # --no-daemon without systemd
# open a new shell so that `nix` is on PATH

# User: clone to ~/.local/share/chezmoi, install packages/*.nix from that clone, then place config files
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init upnt
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi apply
gh auth login   # git uses gh for GitHub credentials (.gitconfig)

# GUI (once, Debian family). Needs Debian 13 / Ubuntu 26.04 or later: alacritty.toml uses
# Alacritty 0.14+ keys, and older releases ship 0.13. apt is used rather than Nix so that the
# distribution's GPU driver works without a wrapper.
sudo apt-get install -y $(grep -vE '^\s*(#|$)' ~/.local/share/chezmoi/packages/debian-gui.txt)
curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
sudo apt-get install -y /tmp/chrome.deb   # also registers Google's apt repository for updates
```

#### macOS

zsh is already the default login shell.

```bash
sh <(curl -fsSL https://nixos.org/nix/install)
# open a new shell so that `nix` is on PATH
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init upnt
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi apply
gh auth login   # git uses gh for GitHub credentials (.gitconfig)
```

macOS does not read fonts from `~/.nix-profile`. Copy them once, and again after the fonts in
`packages/fonts.nix` change:

```bash
mkdir -p ~/Library/Fonts/nix && find -L ~/.nix-profile/share/fonts -type f \( -name '*.ttf' -o -name '*.otf' \) -exec cp -f {} ~/Library/Fonts/nix/ ;
```

#### Windows

Run in a normal PowerShell (not as Administrator). winget asks for elevation per package when needed.

```powershell
winget install --id Git.Git -s winget
winget install --id twpayne.chezmoi -s winget
chezmoi init --apply upnt
winget configure -f "$HOME\.local\share\chezmoi\packages\windows.winget" --accept-configuration-agreements

# Visual Studio needs workload options, which winget configure cannot pass
winget install --id Microsoft.VisualStudio.2022.Community -s winget `
  --override "--add Microsoft.VisualStudio.Workload.NativeDesktop;includeRecommended --focusedUi --wait"
```

chezmoi places the PowerShell profile at `$PROFILE` (`Documents\PowerShell`, or `OneDrive\Documents\PowerShell`
when OneDrive backs up Documents; `chezmoi init` detects which). If the Documents folder moves later, run
`chezmoi init` again.

The prompt is pure-pwsh, from the PowerShell Gallery (not in winget).
The profile loads it when it is installed:

```powershell
Install-Module pure-pwsh
```

Other effective applications (insufficient winget supports):

- Discord
- LINE
- Slack
- Zoom Workplace

### Updates

Versions are pinned by `flake.lock` and `nvim/nvim-pack-lock.json`. To update them, whenever you like:

1. Actions → *Update lock files* → *Run workflow*
   ([`update-locks.yml`](.github/workflows/update-locks.yml)). It updates both lock files in one pull
   request and starts CI on it, which builds every NixOS host and the common packages.
2. Merge it when CI passes. Nothing reaches a machine until you apply it there:

| OS | System | User packages | Config files |
|---|---|---|---|
| NixOS | `sudo nixos-rebuild switch --flake ~/.local/share/chezmoi` after `chezmoi update` | (part of the system) | `chezmoi update` |
| Other Linux / macOS | OS's own updater | `nix profile upgrade --all` after `chezmoi update` | `chezmoi update` |
| Windows | `winget configure -f ...` / `winget upgrade --all` | (part of the system) | `chezmoi update` |

`chezmoi update` pulls the clone in `~/.local/share/chezmoi`; `nixos-rebuild` and
`nix profile upgrade` then build from that clone, so everything stays on the same commit.
To update by hand instead, run `nix flake update` and, in Neovim, `:lua vim.pack.update()` (it writes
`nvim/nvim-pack-lock.json` through the `~/.config/nvim` link), then commit and push.

#### Neovim config

`~/.config/nvim` is a link to `nvim/` in the chezmoi source, so edits there are edits to the repository.
Plugins are installed by Neovim's built-in `vim.pack` at the revisions in `nvim-pack-lock.json`; tree-sitter
parsers are built by nvim-treesitter and follow its pinned revision.

#### Cleaning up

NixOS removes generations older than 30 days every week and keeps 10 boot entries. With `nix profile`,
clean up by hand now and then:

```bash
nix profile wipe-history --older-than 30d && nix store gc
```

The update workflow uses the default `GITHUB_TOKEN`, which needs *Settings → Actions → General →
Allow GitHub Actions to create and approve pull requests*. Pull requests and pushes made with that token
do not trigger other workflows, so the workflow starts CI itself (`workflow_dispatch`) on the pull request
branch; its result shows on the pull request. Alternatively, add a repository secret `FLAKE_UPDATE_TOKEN`
(a fine-grained personal access token with *Contents* and *Pull requests* set to read and write): the
pull request is then made with it, and CI starts as for any other pull request.

## Features

### Unix-like (NixOS, Debian family, other Linux, macOS)

The same CLI tools, shell and editor everywhere, pinned by `flake.lock`.

- zsh with pure, autosuggestions and syntax highlighting; fzf key bindings (Ctrl-R / Ctrl-T / Alt-C) in zsh and bash
- Neovim with a small config (`nvim/`): appearance, tree-sitter highlighting and fzf-lua
- One tmux session per ghq repository, picked with fzf (`tm`, or `prefix + g` in tmux)
- Git with delta, GitHub CLI, lazygit
- GUI: GNOME, Alacritty and Chrome on NixOS; Alacritty and Chrome via apt on the Debian family

![ui](./images/linux_ui.png)

### Windows

Native Windows tools from winget, with the same CLI tools where they exist. Development happens in
Docker containers, as on the other systems (see DESIGN.md); WSL is not used.

- PowerShell with pure-pwsh and the same `ll` / `lt` as on Unix; `tm` changes to a ghq repository (no tmux)
- Neovim (no config yet: see DESIGN.md), Visual Studio Code, Visual Studio
- Git with delta, GitHub CLI, lazygit

![ui](./images/windows_ui.png)
