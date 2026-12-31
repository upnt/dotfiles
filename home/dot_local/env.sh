# ログインシェルで設定する環境変数。bash（~/.local/bash/.profile）と
# zsh（~/.local/zsh/.zprofile）の両方から読むので POSIX sh で書く。
# マシン固有のものは ~/.local/bash_local/.profile か ~/.local/zsh_local/.zprofile に書く。

# Nix を単一ユーザー（--no-daemon）で入れた場合の PATH など。インストーラはこの読み込みを
# ~/.profile と ~/.zshenv に書き足すが、どちらも chezmoi が上書きするのでここで読む。
# マルチユーザー版は /etc 側で読まれ、NixOS では OS が設定するので、このファイルはない。
if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
  . "$HOME/.nix-profile/etc/profile.d/nix.sh"
fi

case ":$PATH:" in
*":$HOME/.local/bin:"*) ;;
*) PATH="$HOME/.local/bin:$PATH" ;;
esac
export PATH

export EDITOR=nvim
export LESS='-g -i -M -R -S -W -z-4 -x4'
export GHQ_ROOT="$HOME/workspace"
export GHUX_ALIASES_PATH="$HOME/.ghuxrc"

# colored GCC warnings and errors
export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'
