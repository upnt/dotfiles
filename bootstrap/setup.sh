#!/usr/bin/env bash
# Unix 系（NixOS / その他の Linux / WSL / macOS）のセットアップ。何度実行してもよい（更新にも使う）。
#   0. リポジトリを最新にする（全マシンを同じ flake.lock に揃える）
#   1. OS ごとのパッケージを入れる
#        NixOS    : nixos-rebuild switch（nixos/hosts/<hostname>）。無ければ --host で雛形を作る
#        Linux    : Nix → packages/common.nix（ディストロ非依存）。Debian 系は GUI も apt で入れる
#        macOS    : Nix → packages/common.nix（nix-darwin は未対応）
#   2. ログインシェルを zsh にする
#   3. chezmoi で設定ファイルを置く
#
# 使い方:
#   bootstrap/setup.sh                  # 通常
#   bootstrap/setup.sh --host NAME      # NixOS の新しいマシン（nixos/hosts/NAME を作って適用する）
# 環境変数:
#   DOTFILES_NO_GUI=1    GUI アプリを入れない
#   DOTFILES_NO_PULL=1   リポジトリを更新しない
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NIX_FEATURES=(--extra-experimental-features "nix-command flakes")
NEW_HOST=""

log() { echo "==> $*"; }
die() {
  echo "error: $*" >&2
  exit 1
}

# root ならそのまま、そうでなければ sudo で実行する
as_root() {
  if [[ $EUID -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

detect_os() {
  case "$(uname -s)" in
  Darwin) echo macos ;;
  Linux)
    # shellcheck disable=SC1091
    . /etc/os-release
    if [[ "${ID:-}" == nixos ]]; then echo nixos; else echo linux; fi
    ;;
  *) echo unsupported ;;
  esac
}

is_wsl() { grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; }

is_debian_family() {
  # shellcheck disable=SC1091
  (. /etc/os-release && [[ "${ID:-}" == debian || " ${ID_LIKE:-} " == *" debian "* ]])
}

want_gui() { [[ -z "${DOTFILES_NO_GUI:-}" ]] && ! is_wsl; }

update_repo() {
  [[ -n "${DOTFILES_NO_PULL:-}" ]] && return
  if ! git -C "$REPO_DIR" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
    log "Skipping git pull (no upstream branch)"
  elif [[ -n "$(git -C "$REPO_DIR" status --porcelain)" ]]; then
    log "Skipping git pull (uncommitted changes)"
  else
    log "Updating repository"
    git -C "$REPO_DIR" pull --ff-only
  fi
}

# ---------------------------------------------------------------- NixOS

# /etc/nixos からマシン固有の値を読み取り、nixos/hosts/<name>/ を作る
scaffold_nixos_host() {
  local name="$1" dir="$REPO_DIR/nixos/hosts/$1"
  local conf=/etc/nixos/configuration.nix
  [[ -e "$dir" ]] && die "$dir already exists"
  [[ -d /sys/firmware/efi ]] || die "BIOS boot is not supported by the scaffold; create $dir manually"

  local state_version layout keymap
  state_version="$(sed -nE 's/^\s*system\.stateVersion\s*=\s*"([^"]+)".*/\1/p' "$conf" | head -1)"
  layout="$(sed -nE 's/^\s*layout\s*=\s*"([^"]*)".*/\1/p' "$conf" | head -1)"
  keymap="$(sed -nE 's/^\s*console\.keyMap\s*=\s*"([^"]*)".*/\1/p' "$conf" | head -1)"
  [[ -n "$state_version" ]] || die "system.stateVersion not found in $conf"

  log "Creating $dir"
  mkdir -p "$dir"
  cp /etc/nixos/hardware-configuration.nix "$dir/"
  cat >"$dir/default.nix" <<EOF
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
  ];

  networking.hostName = "$name";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  services.xserver.xkb = {
    layout = "${layout:-us}";
    variant = "";
  };
  console.keyMap = "${keymap:-us}";

  # インストールした時点の版。変更しない。
  system.stateVersion = "$state_version";
}
EOF
  # flake は git に登録されたファイルしか読まない
  git -C "$REPO_DIR" add "$dir"
  log "Created $dir (commit and push it after this setup)"
}

setup_nixos() {
  local host
  host="${NEW_HOST:-$(cat /proc/sys/kernel/hostname)}"
  if [[ ! -d "$REPO_DIR/nixos/hosts/$host" ]]; then
    [[ -n "$NEW_HOST" ]] || die "no configuration for host '$host'. Run with --host <name> to create one"
    scaffold_nixos_host "$host"
  fi
  log "Applying nixosConfigurations.$host"
  # ビルドは自分のユーザーで行い、適用のときだけ sudo を使う（root にリポジトリを読ませない）
  local -a elevate=()
  [[ $EUID -ne 0 ]] && elevate=(--sudo)
  nixos-rebuild switch "${elevate[@]}" --flake "$REPO_DIR#$host" \
    --option experimental-features "nix-command flakes"
}

# ---------------------------------------------------------------- other Linux / macOS

setup_debian_family() {
  log "Updating apt packages"
  as_root apt-get update -yq
  as_root apt-get upgrade -yq
  # Nix のインストールに必要なもの
  as_root apt-get install -yq --no-install-recommends ca-certificates curl git xz-utils

  if is_wsl; then
    # Windows のクリップボードを clip で使えるようにする
    for name in clip clip.exe; do
      if ! command -v "$name" >/dev/null; then
        as_root ln -s /mnt/c/Windows/system32/clip.exe "/usr/local/bin/$name"
      fi
    done
  fi

  if want_gui; then
    log "Installing GUI packages"
    local -a gui
    mapfile -t gui < <(grep -vE '^\s*(#|$)' "$REPO_DIR/packages/debian-gui.txt")
    if ((${#gui[@]})); then as_root apt-get install -yq --no-install-recommends "${gui[@]}"; fi

    # Chrome の .deb は、更新用に Google の apt リポジトリも登録する
    if ! command -v google-chrome-stable >/dev/null; then
      log "Installing Google Chrome"
      local deb
      deb="$(mktemp --suffix=.deb)"
      curl -fsSL -o "$deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
      as_root apt-get install -yq "$deb"
      rm -f "$deb"
    fi
  fi
}

install_nix() {
  if command -v nix >/dev/null; then return; fi
  local -a required=(curl)
  [[ "$(uname -s)" == Linux ]] && required+=(xz)
  for cmd in "${required[@]}"; do
    command -v "$cmd" >/dev/null || die "$cmd is required to install Nix"
  done
  log "Installing Nix"
  if [[ "$(uname -s)" == Darwin || -d /run/systemd/system ]]; then
    sh <(curl -fsSL https://nixos.org/nix/install) --daemon --yes
    # shellcheck disable=SC1091
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  else
    # systemd が無い環境（コンテナ、systemd 無しの WSL）はシングルユーザーで入れる
    sh <(curl -fsSL https://nixos.org/nix/install) --no-daemon --yes
    # shellcheck disable=SC1091
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
  fi
}

install_common_packages() {
  if nix "${NIX_FEATURES[@]}" profile list --json | grep -q -- '-dotfiles-common'; then
    log "Upgrading packages/common.nix"
    nix "${NIX_FEATURES[@]}" profile upgrade --all
  else
    log "Installing packages/common.nix"
    nix "${NIX_FEATURES[@]}" profile install "$REPO_DIR#default"
  fi
}

# Nix で入れた zsh をログインシェルにする（NixOS は設定で行う）
set_login_shell() {
  local zsh="$HOME/.nix-profile/bin/zsh"
  [[ -x "$zsh" ]] || return
  local user current
  user="$(id -un)"
  if [[ "$(uname -s)" == Darwin ]]; then
    current="$(dscl . -read "/Users/$user" UserShell | awk '{print $2}')"
  else
    current="$(getent passwd "$user" | cut -d: -f7)"
  fi
  [[ "$current" == "$zsh" ]] && return
  command -v chsh >/dev/null || {
    log "chsh not found; skipping login shell change"
    return
  }
  log "Setting login shell to $zsh"
  grep -qxF "$zsh" /etc/shells || echo "$zsh" | as_root tee -a /etc/shells >/dev/null
  as_root chsh -s "$zsh" "$user"
}

# ---------------------------------------------------------------- dotfiles

apply_dotfiles() {
  log "Applying dotfiles"
  local -a chezmoi
  if command -v chezmoi >/dev/null; then
    chezmoi=(chezmoi)
  elif [[ -x "$HOME/.nix-profile/bin/chezmoi" ]]; then
    chezmoi=("$HOME/.nix-profile/bin/chezmoi")
  else
    chezmoi=(nix "${NIX_FEATURES[@]}" run nixpkgs#chezmoi --)
  fi
  # 設定ファイルを直接書き換えた箇所（リポジトリとの差）を、上書きする前に知らせる
  if [[ -n "$("${chezmoi[@]}" --source "$REPO_DIR" diff --exclude externals 2>/dev/null)" ]]; then
    log "Some files differ from the repository and will be updated (see: chezmoi diff)"
  fi
  "${chezmoi[@]}" init --apply --source "$REPO_DIR"

  # zsh の設定を事前にコンパイルしておく（古い .zwc は zsh が自動で無視する）
  local zsh
  zsh="$(command -v zsh || echo "$HOME/.nix-profile/bin/zsh")"
  if [[ -x "$zsh" ]]; then
    for file in ~/.local/zsh/.* ~/.local/zsh/.zsh_functions/* ~/.local/zsh_local/.*; do
      if [[ -f "$file" && "$file" != *.zwc && "$file" != *.zsh_history && "$file" != *.zcompdump ]]; then
        "$zsh" -c "zcompile '$file'"
      fi
    done
  fi
}

main() {
  while (($#)); do
    case "$1" in
    --host)
      NEW_HOST="${2:?--host needs a name}"
      shift 2
      ;;
    *) die "unknown argument: $1" ;;
    esac
  done

  local os
  os="$(detect_os)"
  log "Detected: $os$(is_wsl && echo ' (WSL)')"
  update_repo

  case "$os" in
  nixos)
    setup_nixos
    ;;
  linux)
    if is_debian_family; then setup_debian_family; fi
    install_nix
    install_common_packages
    set_login_shell
    ;;
  macos)
    install_nix
    install_common_packages
    set_login_shell
    ;;
  *)
    die "unsupported OS"
    ;;
  esac

  apply_dotfiles
}

main "$@"
