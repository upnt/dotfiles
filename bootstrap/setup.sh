#!/usr/bin/env bash
# Unix 系（NixOS / Debian 系 / WSL / macOS）のセットアップ。何度実行してもよい（更新にも使う）。
#   1. OS ごとのパッケージを入れる
#        Debian 系: apt（最低限 + GUI）→ Nix → packages/common.nix
#        macOS    : Nix → packages/common.nix（nix-darwin は未対応）
#        NixOS    : /etc/nixos/flake.nix を置く（初回）→ nixos-rebuild switch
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

# マシン固有の設定は /etc/nixos に置き、/etc/nixos/flake.nix からこのリポジトリの
# nixosModules.default を読み込む（リポジトリにはマシンの情報を入れない）。
setup_nixos() {
  local machine_flake=/etc/nixos/flake.nix
  local nix_opts=(--option experimental-features "nix-command flakes")

  if [[ ! -f "$machine_flake" ]]; then
    local host
    host="$(cat /proc/sys/kernel/hostname)"
    log "Creating $machine_flake (host: $host)"
    sed -e "s|@DOTFILES@|git+file://$REPO_DIR|" -e "s|@HOST@|$host|" \
      "$REPO_DIR/nixos/machine/flake.nix" | sudo tee "$machine_flake" >/dev/null
    cat <<EOF

Next steps (only once for this machine):
  1. Reduce /etc/nixos/configuration.nix to machine-specific settings
     (hardware-configuration.nix import, boot loader, networking.hostName,
      keyboard layout, system.stateVersion). The rest comes from this repository.
  2. sudo nixos-rebuild switch ${nix_opts[*]@Q}
  3. Re-run this script.

EOF
    return
  fi

  log "Updating dotfiles input of $machine_flake"
  sudo nix "${nix_opts[@]}" flake update dotfiles --flake /etc/nixos
  log "Applying NixOS configuration"
  sudo nixos-rebuild switch "${nix_opts[@]}"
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
    setup_nixos
    ;;
  *)
    echo "Unsupported OS" >&2
    exit 1
    ;;
  esac

  apply_dotfiles
}

main "$@"
