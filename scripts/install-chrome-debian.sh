#!/bin/sh
# Explicit system setup, not a chezmoi hook. Run as the normal user.
set -eu
umask 077

if [ "$(id -u)" = 0 ]; then
  echo "Run as the normal user; sudo is requested only for system changes." >&2
  exit 1
fi
if [ "$(dpkg --print-architecture)" != amd64 ]; then
  echo "This installer supports amd64 only." >&2
  exit 1
fi

temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
trap 'exit 1' HUP INT TERM
curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL \
  https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
  -o "$temp/google-chrome.deb"
test "$(dpkg-deb -f "$temp/google-chrome.deb" Package)" = google-chrome-stable
test "$(dpkg-deb -f "$temp/google-chrome.deb" Architecture)" = amd64
sudo apt-get install -y "$temp/google-chrome.deb" unattended-upgrades

# Permit signed updates from Google's origin; do not enable arbitrary third-party origins.
cat > "$temp/52dotfiles-chrome" <<'EOF'
Unattended-Upgrade::Origins-Pattern {
  "origin=Google LLC,label=Google,suite=stable,site=dl.google.com";
};
EOF
cat > "$temp/dotfiles-google-chrome" <<'EOF'
Package: google-chrome-stable
Pin: origin "dl.google.com"
Pin-Priority: 990
EOF
cat > "$temp/20dotfiles-auto-upgrades" <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
sudo install -m 644 "$temp/52dotfiles-chrome" /etc/apt/apt.conf.d/52dotfiles-chrome
sudo install -m 644 "$temp/dotfiles-google-chrome" /etc/apt/preferences.d/dotfiles-google-chrome
sudo install -m 644 "$temp/20dotfiles-auto-upgrades" /etc/apt/apt.conf.d/20dotfiles-auto-upgrades
sudo apt-get update
sudo systemctl enable --now apt-daily.timer apt-daily-upgrade.timer
echo "Chrome updates are enabled. Restart Chrome after updates."
