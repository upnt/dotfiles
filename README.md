# dotfiles

[![CodeQL](https://github.com/upnt/dotfiles/actions/workflows/github-code-scanning/codeql/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/github-code-scanning/codeql)
[![CI](https://github.com/upnt/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/ci.yml)

Packages are managed per OS (Nix / winget), and config files are placed by chezmoi.

## Layout

| Path | Role |
|---|---|
| `flake.nix`, `packages/common.nix`, `packages/fonts.nix` | Common CLI tools and fonts for Unix-like systems (Nix) |
| `nixos/modules/` | NixOS settings shared by all hosts (`base.nix`) and by desktops (`desktop.nix`) |
| `nixos/hosts/<hostname>/` | Per-machine NixOS settings: generated `hardware-configuration.nix` and a few lines (hostname, boot loader, keyboard layout, `stateVersion`) |
| `packages/debian-gui.txt` | GUI applications for Debian family (apt) |
| `packages/windows.winget` | Packages for Windows (`winget configure`) |
| `home/` | Config files placed by chezmoi. Its only script keeps the Nix profile in sync with `flake.lock` on non-NixOS systems |

## Support

| OS | CLI | GUI |
|---|---|---|
| NixOS | Nix | Nix |
| Debian / Ubuntu | Nix | apt |
| Other Linux distributions | Nix | — |
| WSL | Nix | — (use Windows) |
| macOS | Nix | not yet configured (nix-darwin) |
| Windows | winget | winget |

## Setup

The setup is split into two layers.

| Layer | Contents | How | When |
|---|---|---|---|
| System | OS settings, system-wide apps, Nix itself, login shell | NixOS / `winget configure` / the one-time commands below (needs sudo or UAC) | Once per machine (NixOS updates itself daily) |
| User | CLI tools (`packages/common.nix`), config files | `chezmoi` (no sudo) | Any time |

### New machine

#### NixOS

Create the user `shunsuke` in the installer. git is not installed by default, so clone with a
temporary shell. If the machine is not in `nixos/hosts/` yet, add it first with a unique hostname.

```bash
nix-shell -p git --run "git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi"
cd ~/.local/share/chezmoi

# Only for a new machine: copy the generated hardware config and a host file
mkdir nixos/hosts/<hostname>
cp /etc/nixos/hardware-configuration.nix nixos/hosts/<hostname>/
cp nixos/hosts/workstation/default.nix nixos/hosts/<hostname>/
# then edit hostName, keyboard layout and stateVersion (see /etc/nixos/configuration.nix)
git add nixos/hosts/<hostname>

nixos-rebuild switch --sudo --flake .#<hostname> --option experimental-features "nix-command flakes"
chezmoi init --apply
```

Commit and push the new host. After that, every NixOS machine follows this repository's
`flake.lock` through `system.autoUpgrade` (daily). Local changes that are not pushed are reverted
on the next upgrade.

#### Other Linux / WSL

```bash
# System (once). Other distributions: install curl, git, xz and zsh with their package manager.
sudo apt-get install -y curl git xz-utils zsh
sudo chsh -s /usr/bin/zsh "$USER"
sh <(curl -fsSL https://nixos.org/nix/install) --daemon   # --no-daemon without systemd
# open a new shell so that `nix` is on PATH

# User (installs packages/common.nix through Nix, then places config files)
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init --apply upnt

# GUI (once, Debian family except WSL)
sudo apt-get install -y $(grep -vE '^\s*(#|$)' ~/.local/share/chezmoi/packages/debian-gui.txt)
curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
sudo apt-get install -y /tmp/chrome.deb   # also registers Google's apt repository for updates
```

#### macOS

zsh is already the default login shell.

```bash
sh <(curl -fsSL https://nixos.org/nix/install)
# open a new shell so that `nix` is on PATH
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init --apply upnt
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

If you're a OneDrive user, simply add the following script to enhance your setup!
Just drop it into
`$HOME\OneDrive\Documents\PowerShell\Microsoft.PowerShell_profile.ps1`,

```powershell:Microsoft.PowerShell_profile.ps1
. "$Home\AppData\Local\PowerShell\Microsoft.PowerShell_profile.ps1"
Import-Module pure-pwsh
```

and install from the gallery

```pwsh
Install-Module pure-pwsh
```

Other effective applications (insufficient winget supports):

- Discord
- LINE
- Slack
- Zoom Workplace

### Updates

| OS | System | User |
|---|---|---|
| NixOS | automatic (`system.autoUpgrade`, daily) | `chezmoi update` |
| Other Linux / WSL / macOS | OS's own updater | `chezmoi update` (also syncs Nix packages when `flake.lock` changes) |
| Windows | `winget configure -f ...` / `winget upgrade --all` | `chezmoi update` |

To update versions everywhere, run `nix flake update` in this repository, commit and push.

## Features

### Windows PowerShell

The development environment is lightweight and fast because it is designed for WSL.

- [x] Graphical UI

  - Graphical, highly functional editor (Neovim with AstroNvim)

  ![ui](./images/windows_ui.png)

- [x] Git and GitHub cli
- [x] GUI applications for development

### Debian (including WSL)

The development environment provides a consistent interface and workflow across all languages.

- [x] Graphical UI

  - Graphical, highly functional editor (Neovim with AstroNvim)
  - Repository management on tmux with fzf

  ![ui](./images/linux_ui.png)

- [x] Git and GitHub cli
- [x] GUI applications for development (only Linux GUI)
