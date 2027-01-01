{
  lib,
  writeShellApplication,
  writeText,
  bubblewrap,
  coreutils,
  opencode,
  git,
  ripgrep,
  fd,
  cacert,
}:
let
  config = writeText "opencode-sandbox.json" (
    builtins.toJSON {
      "$schema" = "https://opencode.ai/config.json";
      update = "disable";
      automations = false;
      permissions = [
        {
          action = "*";
          resource = "*";
          effect = "ask";
        }
        {
          action = "question";
          resource = "*";
          effect = "allow";
        }
      ];
      policies = [
        {
          action = "plugin.use";
          resource = "*";
          effect = "deny";
        }
        {
          action = "mcp.use";
          resource = "*";
          effect = "deny";
        }
        {
          action = "experimental.server.pair";
          resource = "*";
          effect = "deny";
        }
      ];
    }
  );
in
writeShellApplication {
  name = "opencode-safe";
  runtimeInputs = [
    bubblewrap
    coreutils
  ];
  text = ''
    # Usage: opencode-safe [project-directory] [OpenCode options...]
    # Network is needed for the model provider; this is not an egress firewall.
    umask 077
    project=$(realpath -- "''${1:-$PWD}")
    if [ "$#" -gt 0 ]; then shift; fi
    test -d "$project"
    home=$(realpath -- "$HOME")
    case "$home/" in
      "$project/"*)
        echo "Refusing to expose the home directory or one of its ancestors." >&2
        exit 1
        ;;
    esac
    id=$(printf '%s' "$project" | sha256sum)
    id=''${id%% *}
    state="''${XDG_DATA_HOME:-$HOME/.local/share}/opencode-sandbox/$id"
    mkdir -p "$state/home/.config/opencode"
    chmod 700 "$state" "$state/home"
    exec bwrap \
      --unshare-all --share-net --die-with-parent --new-session --cap-drop ALL \
      --clearenv \
      --ro-bind /nix/store /nix/store \
      --proc /proc --dev /dev --tmpfs /tmp \
      --dir /run --dir /etc --dir /etc/ssl --dir /etc/ssl/certs \
      --ro-bind ${cacert}/etc/ssl/certs/ca-bundle.crt /etc/ssl/certs/ca-certificates.crt \
      --ro-bind-try /etc/resolv.conf /etc/resolv.conf \
      --ro-bind-try /etc/hosts /etc/hosts \
      --bind "$state/home" /home/opencode \
      --ro-bind ${config} /home/opencode/.config/opencode/opencode.json \
      --bind "$project" /workspace \
      --chdir /workspace \
      --setenv HOME /home/opencode \
      --setenv USER opencode \
      --setenv TERM "''${TERM:-xterm-256color}" \
      --setenv LANG C.UTF-8 \
      --setenv PATH ${
        lib.makeBinPath [
          opencode
          git
          ripgrep
          fd
          coreutils
        ]
      } \
      --setenv SSL_CERT_FILE /etc/ssl/certs/ca-certificates.crt \
      --setenv NIX_SSL_CERT_FILE /etc/ssl/certs/ca-certificates.crt \
      ${lib.getExe opencode} --standalone "$@"
  '';
}
