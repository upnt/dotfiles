#!/usr/bin/env bash
# Unix 系（NixOS / Debian 系 / WSL / macOS）のセットアップ。何度実行してもよい（更新にも使う）。
#   1. OS ごとのパッケージを入れる
#        Debian 系: apt（最低限 + GUI）→ Nix → packages/common.nix
#        macOS    : Nix → packages/common.nix（nix-darwin は未対応）
#        NixOS    : nixos-rebuild switch（nixos/hosts/<hostname> がある場合）
#   2. chezmoi で設定ファイルを置く
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NIX=(nix --extra-experimental-features "nix-command flakes")

log() { echo "==> $*"; }

detect_os() {
  case "$(uname -s)" in
  Darwin) echo macos ;;
  Linux)
    # shellcheck disable=SC1091
    . /etc/os-release
    if [[ "${ID:-}" == nixos ]]; then
      echo nixos
    elif [[ "${ID:-}" == debian || " ${ID_LIKE:-} " == *" debian "* ]]; then
      echo debian
    else
      echo unsupported
    fi
    ;;
  *) echo unsupported ;;
  esac
}

is_wsl() { grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; }

apt_install() {
  sudo apt-get install -yq --no-install-recommends "$@"
}

setup_debian() {
  log "Updating apt packages"
  sudo apt-get update -yq
  sudo apt-get upgrade -yq

  # Nix を入れるのに必要なもの、ログインシェル（/etc/shells への登録が要るため apt で入れる）
  log "Installing base packages"
  apt_install ca-certificates curl git xz-utils zsh

  if is_wsl; then
    # Windows のクリップボードを clip で使えるようにする
    for name in clip clip.exe; do
      if ! command -v "$name" >/dev/null; then
        sudo ln -s /mnt/c/Windows/system32/clip.exe "/usr/local/bin/$name"
      fi
    done
  else
    log "Installing GUI packages"
    mapfile -t gui < <(grep -vE '^\s*(#|$)' "$REPO_DIR/packages/debian-gui.txt")
    if ((${#gui[@]})); then apt_install "${gui[@]}"; fi

    # Chrome の .deb は、更新用に Google の apt リポジトリも登録する
    if ! command -v google-chrome-stable >/dev/null; then
      log "Installing Google Chrome"
      local deb
      deb="$(mktemp --suffix=.deb)"
      curl -fsSL -o "$deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
      apt_install "$deb"
      rm -f "$deb"
    fi
  fi
}

install_nix() {
  if command -v nix >/dev/null; then return; fi
  log "Installing Nix"
  sh <(curl -fsSL https://nixos.org/nix/install) --daemon --yes
  # shellcheck disable=SC1091
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
}

install_common_packages() {
  if "${NIX[@]}" profile list --json | grep -q -- '-dotfiles-common'; then
    log "Upgrading packages/common.nix"
    "${NIX[@]}" profile upgrade --all
  else
    log "Installing packages/common.nix"
    "${NIX[@]}" profile install "$REPO_DIR#default"
  fi
}

apply_dotfiles() {
  log "Applying dotfiles"
  local -a chezmoi
  if command -v chezmoi >/dev/null; then
    chezmoi=(chezmoi)
  elif [[ -x "$HOME/.nix-profile/bin/chezmoi" ]]; then
    chezmoi=("$HOME/.nix-profile/bin/chezmoi")
  else
    chezmoi=("${NIX[@]}" run nixpkgs#chezmoi --)
  fi
  "${chezmoi[@]}" init --apply --source "$REPO_DIR"

  # zsh の設定を事前にコンパイルしておく（古い .zwc は zsh が自動で無視する）
  if command -v zsh >/dev/null; then
    for file in ~/.local/zsh/.* ~/.local/zsh/.zsh_functions/* ~/.local/zsh_local/.*; do
      if [[ -f "$file" && "$file" != *.zwc && "$file" != *.zsh_history && "$file" != *.zcompdump ]]; then
        zsh -c "zcompile '$file'"
      fi
    done
  fi
}

main() {
  local os
  os="$(detect_os)"
  log "Detected: $os$(is_wsl && echo ' (WSL)')"

  case "$os" in
  debian)
    setup_debian
    install_nix
    install_common_packages
    ;;
  macos)
    install_nix
    install_common_packages
    ;;
  nixos)
    local host
    host="$(hostname)"
    if [[ -d "$REPO_DIR/nixos/hosts/$host" ]]; then
      log "Applying nixosConfigurations.$host"
      sudo nixos-rebuild switch --flake "$REPO_DIR#$host"
    else
      log "NixOS: no configuration for host '$host' (add nixos/hosts/$host)"
    fi
    ;;
  *)
    echo "Unsupported OS" >&2
    exit 1
    ;;
  esac

  apply_dotfiles
}

main "$@"
