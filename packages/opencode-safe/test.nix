{
  callPackage,
  writeShellApplication,
  coreutils,
}:
let
  probe = writeShellApplication {
    name = "opencode";
    text = ''
      test "$HOME" = /home/opencode
      test -z "''${OPENCODE_SANDBOX_PROBE_SECRET:-}"
      test -z "''${SSH_AUTH_SOCK:-}"
      test -z "''${DOCKER_HOST:-}"
      test ! -e /workspace/host-secret
      test ! -e /run/docker.sock
      test -f /home/opencode/.config/opencode/opencode.json
      printf 'isolated\n' > /workspace/probe-output
    '';
  };
  sandbox = callPackage ./default.nix { opencode = probe; };
in
writeShellApplication {
  name = "test-opencode-safe";
  runtimeInputs = [ coreutils ];
  text = ''
    temp=$(mktemp -d)
    trap 'rm -rf "$temp"' EXIT
    mkdir -p "$temp/host-home" "$temp/project"
    printf 'test sentinel, not a credential\n' > "$temp/host-home/secret"
    ln -s "$temp/host-home/secret" "$temp/project/host-secret"
    export HOME="$temp/host-home"
    export XDG_DATA_HOME="$temp/data"
    export OPENCODE_SANDBOX_PROBE_SECRET=sentinel
    export SSH_AUTH_SOCK="$temp/host-agent"
    export DOCKER_HOST=unix:///run/docker.sock
    ${sandbox}/bin/opencode-safe "$temp/project"
    test "$(cat "$temp/project/probe-output")" = isolated
    if ${sandbox}/bin/opencode-safe "$HOME"; then
      echo "Home directory was incorrectly accepted" >&2
      exit 1
    fi
    echo "OpenCode sandbox isolation checks passed"
  '';
}
