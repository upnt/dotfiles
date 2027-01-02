#!/bin/sh
# Exercise installer failure paths without installing anything or invoking sudo.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
real_sh=$(command -v sh)
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$temp/bin" "$temp/configs"
export TEST_EXEC_LOG="$temp/executed" TEST_SUDO_LOG="$temp/sudo" TEST_CONFIGS="$temp/configs"

cat > "$temp/bin/curl" <<'EOF'
#!/bin/sh
if [ "${TEST_FETCH_FAIL:-0}" = 1 ]; then exit 22; fi
for output do :; done
printf 'inert test fixture\n' > "$output"
EOF
cat > "$temp/bin/sha256sum" <<'EOF'
#!/bin/sh
printf '%s  %s\n' "$TEST_DIGEST" "$1"
EOF
cat > "$temp/bin/sh" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$TEST_EXEC_LOG"
EOF
cat > "$temp/bin/id" <<'EOF'
#!/bin/sh
printf '%s\n' "${TEST_UID:-1000}"
EOF
cat > "$temp/bin/dpkg" <<'EOF'
#!/bin/sh
printf '%s\n' "${TEST_ARCH:-amd64}"
EOF
cat > "$temp/bin/dpkg-deb" <<'EOF'
#!/bin/sh
case "$3" in
  Package) printf '%s\n' "${TEST_PACKAGE:-google-chrome-stable}" ;;
  Architecture) printf '%s\n' "${TEST_ARCH:-amd64}" ;;
esac
EOF
cat > "$temp/bin/sudo" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$TEST_SUDO_LOG"
if [ "$1" = install ]; then cp "$4" "$TEST_CONFIGS/${5##*/}"; fi
EOF
for file in "$temp/bin/"*; do
  { printf '#!%s\n' "$real_sh"; tail -n +2 "$file"; } > "$file.new"
  mv "$file.new" "$file"
done
chmod +x "$temp/bin/"*
export PATH="$temp/bin:$PATH"

export TEST_DIGEST=mismatch
if "$real_sh" "$root/scripts/install-nix.sh" --no-daemon --yes; then
  echo "Installer incorrectly accepted a checksum mismatch" >&2
  exit 1
fi
test ! -e "$TEST_EXEC_LOG"
export TEST_FETCH_FAIL=1
if "$real_sh" "$root/scripts/install-nix.sh"; then exit 1; fi
test ! -e "$TEST_EXEC_LOG"
unset TEST_FETCH_FAIL

# Mock only the digest and executor to check argument forwarding; no upstream code runs.
TEST_DIGEST=$(sed -n 's/^expected=//p' "$root/scripts/install-nix.sh")
export TEST_DIGEST
"$real_sh" "$root/scripts/install-nix.sh" --no-daemon --yes
grep -qx -- --no-daemon "$TEST_EXEC_LOG"
grep -qx -- --yes "$TEST_EXEC_LOG"

if TEST_PACKAGE=unexpected "$real_sh" "$root/scripts/install-chrome-debian.sh"; then exit 1; fi
test ! -e "$TEST_SUDO_LOG"
if TEST_UID=0 "$real_sh" "$root/scripts/install-chrome-debian.sh"; then exit 1; fi
test ! -e "$TEST_SUDO_LOG"
"$real_sh" "$root/scripts/install-chrome-debian.sh"
grep -Fq 'origin=Google LLC,label=Google,suite=stable,site=dl.google.com' "$TEST_CONFIGS/52dotfiles-chrome"
grep -Fq 'Package: google-chrome-stable' "$TEST_CONFIGS/dotfiles-google-chrome"
grep -Fq 'Pin-Priority: 990' "$TEST_CONFIGS/dotfiles-google-chrome"
grep -Fq 'Unattended-Upgrade "1"' "$TEST_CONFIGS/20dotfiles-auto-upgrades"
grep -Fq 'systemctl enable --now apt-daily.timer apt-daily-upgrade.timer' "$TEST_SUDO_LOG"
echo "Installer safety checks passed (all downloads and system changes mocked)"
