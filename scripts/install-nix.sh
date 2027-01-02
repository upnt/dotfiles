#!/bin/sh
# Run explicitly with sh; never sourced by the shell or chezmoi.
set -eu
umask 077

version=2.35.6
expected=6f7bf206efb54cd4941fb274930dbc74fdfc16fcb06757ef261c8d7d69cfd60e
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
trap 'exit 1' HUP INT TERM

curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL \
  "https://releases.nixos.org/nix/nix-$version/install" -o "$temp/install"
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$temp/install")
else
  actual=$(shasum -a 256 "$temp/install")
fi
actual=${actual%% *}
if [ "$actual" != "$expected" ]; then
  echo "Nix installer checksum mismatch; refusing to execute" >&2
  exit 1
fi
# The pinned installer also verifies its platform-specific binary archive.
sh "$temp/install" "$@"
