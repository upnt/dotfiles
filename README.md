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
| `bootstrap/` | Setup scripts (install packages, then apply dotfiles). Safe to re-run for updates |
| `home/` | Config files placed by chezmoi (no install scripts) |

## Support

| OS | CLI | GUI |
|---|---|---|
| NixOS | Nix | Nix |
| Debian / Ubuntu | Nix | apt |
| Other Linux distributions | Nix | — |
| WSL | Nix | — (use Windows) |
| macOS | Nix | not yet configured (nix-darwin) |
| Windows | winget | winget |

## Installation

There are two entry points.

| Entry point | What it does |
|---|---|
| `chezmoi init --apply upnt` | Places config files only |
| `bootstrap/setup.sh` / `bootstrap/setup.ps1` | Installs packages, then places config files (for a new machine). Safe to re-run for updates |

### Config files only

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply upnt
```

```powershell
iex "&{$(irm 'https://get.chezmoi.io/ps1')} -- init --apply upnt"
```

### Full setup

Clone this repository to chezmoi's default source directory, then run the setup script.

#### Windows PowerShell (as Administrator)

```powershell
Set-ExecutionPolicy RemoteSigned
winget install Git.Git -s winget
git clone https://github.com/upnt/dotfiles "$HOME\.local\share\chezmoi"
& "$HOME\.local\share\chezmoi\bootstrap\setup.ps1"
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

##### Other effective applications (insufficient winget supports)

- Discord
- LINE
- Slack
- Zoom Workplace

#### NixOS

git is not installed by default, so clone with a temporary shell.

```bash
nix-shell -p git --run "git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi"
~/.local/share/chezmoi/bootstrap/setup.sh
```

For a new machine, create the user `shunsuke` in the installer, then pass a unique hostname.
The script creates `nixos/hosts/<hostname>/` from `/etc/nixos` and switches to it; commit and
push the new directory afterwards.

```bash
~/.local/share/chezmoi/bootstrap/setup.sh --host <hostname>
```

Once pushed, every NixOS machine follows this repository's `flake.lock` through
`system.autoUpgrade` (daily). Local changes that are not pushed are reverted on the next upgrade.

#### Other Linux / WSL / macOS

Requires `curl`, `git` and `xz` (installed automatically on the Debian family).

```bash
sudo apt-get install -y git   # Debian family, if git is missing
git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi
~/.local/share/chezmoi/bootstrap/setup.sh
```

## Features

### Windows PowerShell

The development environment is lightweight and fast because it is designed for WSL.

- [x] Graphical UI

  - Fast and minimal editor (Neovim with denops)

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
