{
  description = "upnt's dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # NixOS 以外向けの同じ版のチャンネル（macOS で使う。26.05 までの nixpkgs-YY.MM-darwin にあたる）
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.11";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-darwin,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      unfreePackages = import ./packages/unfree.nix;
      linuxSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      darwinSystems = [
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      pkgsFor =
        system:
        import (if lib.elem system darwinSystems then nixpkgs-darwin else nixpkgs) {
          inherit system;
          config.allowUnfreePredicate = pkg: lib.elem (lib.getName pkg) unfreePackages;
        };
      forAllSystems = f: lib.genAttrs (linuxSystems ++ darwinSystems) (system: f (pkgsFor system));

      # 書式と shellcheck の検査（`nix flake check`）。シェルの設定ファイルは chezmoi が置くもののうち
      # テンプレートでないもの。テンプレート（*.tmpl）と zsh の設定は shellcheck にかけられない。
      lintChecks = pkgs: {
        workflows = pkgs.runCommand "check-workflows" { nativeBuildInputs = [ pkgs.actionlint ]; } ''
          cd ${./.}
          actionlint -shellcheck= .github/workflows/*.yml
          touch $out
        '';
        format = pkgs.runCommand "check-format" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          cd ${./.}
          # hardware-configuration.nix は nixos-generate-config が作ったまま置く（整形しない）
          find . -name '*.nix' ! -name hardware-configuration.nix -exec nixfmt --check {} +
          touch $out
        '';
        shellcheck = pkgs.runCommand "check-shellcheck" { nativeBuildInputs = [ pkgs.shellcheck ]; } ''
          # SC1091: 読み込む先は実行時のパスなので追わない
          cd ${./home}
          shellcheck -e SC1091 dot_profile dot_bashrc dot_bash_profile \
            dot_local/env.sh dot_local/aliases.sh \
            dot_local/bash/dot_profile dot_local/bash/dot_bashrc
          shellcheck ${./scripts/install-nix.sh} ${./scripts/install-chrome-debian.sh}
          shellcheck ${./scripts/test-installers.sh}
          cd ${./.}
          sh scripts/test-installers.sh
          touch $out
        '';
      };

      # NixOS のホスト。名前がホスト名になり、nixos/hosts/<名前>/ を読み込む。
      # user はインストール時に作成したユーザー（マシンごとに違ってよい）。
      hosts = {
        workstation.user = {
          name = "shunsuke";
          fullName = "Shunsuke Tsukiyama";
        };
      };
      mkHost =
        name:
        { user }:
        lib.nixosSystem {
          specialArgs = { inherit user; };
          modules = [
            ./nixos/hosts/${name}
            { networking.hostName = name; }
          ];
        };
    in
    {
      # NixOS 以外（他の Linux / macOS）で `nix profile add` して使う共通パッケージ
      packages = forAllSystems (
        pkgs:
        {
          default = pkgs.buildEnv {
            name = "dotfiles-common";
            paths =
              import ./packages/common.nix pkgs
              ++ import ./packages/fonts.nix pkgs
              ++ [ (import ./packages/shell-plugins.nix pkgs) ];
          };

          # エディタの層（docs/design.md）。共通パッケージにも含まれる
          editor = pkgs.callPackage ./packages/editor { };

        }
        # 言語サーバー（lsp-<言語>）。コンテナの中でだけ使う
        // import ./packages/lsp.nix pkgs
      );

      # NixOS: `sudo nixos-rebuild switch --flake .`（ホスト名で自動的に選ばれる）
      nixosConfigurations = lib.mapAttrs mkHost hosts;

      # `nix fmt` で *.nix を整形する
      formatter = forAllSystems (
        pkgs:
        pkgs.nixfmt-tree.override {
          settings.formatter.nixfmt.excludes = [ "**/hardware-configuration.nix" ];
        }
      );

      # `nix flake check`: 書式と shellcheck、x86_64-linux では全ホストのビルド
      checks = forAllSystems (
        pkgs:
        lintChecks pkgs
        // lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") (
          lib.mapAttrs (_: host: host.config.system.build.toplevel) self.nixosConfigurations
        )
      );

      # TODO: darwinConfigurations（nix-darwin）
    };
}
