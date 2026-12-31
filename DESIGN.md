# Design

This repository makes the same working environment on every machine and lets it change safely.
Every change to it is judged against the rules below.

## What the repository records

**Decisions are written by hand.** Which tools are used, how they are configured, and which major
version or release channel they follow (for example `nixos-26.11`) are decisions. They change when
we decide, and they are written in this repository directly.

**External changes are pinned and taken in deliberately.** The exact revisions that those decisions
resolve to (nixpkgs, Neovim plugins, language servers) change upstream on their own. They are pinned
in lock files (`flake.lock`, `nvim-pack-lock.json`) and updated only on purpose: one update is one
pull request that updates every lock file at once, so a breakage after an update is explained by
one diff and undone by one revert.

**Nothing installs itself at run time.** A tool that fetches its own dependencies when it runs
(such as a package manager inside the editor) bypasses the lock files and is not used for anything
the lock files can cover.

**Facts about a machine stay with that machine.** Hardware, keyboard layout, host name and the
limits of an OS family (Windows has no Nix; the Debian family takes GPU-dependent GUI applications
from apt) differ between machines, not over time. They are kept in per-host or per-platform places
and do not appear as branches inside shared configuration.

**The repository describes only the current setup.** No migration steps or compatibility shims for
earlier setups: earlier versions are in the git history.

**Tools are used as they are.** Behavior is changed through each tool's own configuration (its
config file or environment variables). Standard commands such as `ls`, `cat` and `exit` are not
redefined; new names (such as `ll`) may be added. Habits and scripts then work the same on machines
without these dotfiles.

## Where development happens

**Toolchains live in project containers.** A project defines only what its CI needs, as a container
image that CI itself runs in. The host has no language toolchains or language servers. This holds on
every host system, Windows included: Windows uses Docker like the others, and WSL is not used.

**The editor runs inside the project container.** A separate Neovim plugin, in the manner of
VS Code's Dev Containers, starts the project's image unchanged, mounts the editor layer (below) into
it, and the host attaches to it as a UI (`nvim --remote-ui`). Because the image is the one CI uses,
the development environment matches CI; the only difference is what is mounted. The plugin has its
own repository because it has users and a lifecycle of its own; this repository only provides the
pieces below in fixed places and forms.

This repository provides:

1. **Host**: terminal, shell, tmux, git, and Neovim as the UI client.
2. **Editor layer** (Linux, built with Nix, pinned by `flake.lock`, mounted read-only): Neovim, git,
   fzf, ripgrep, fd, tree-sitter and a C compiler for its parsers. Nix builds are self-contained down
   to the C library, so the layer runs in any Linux image (glibc or musl). Language servers are
   separate per-language outputs (for example `lsp-python`); the plugin mounts only those for the
   project's languages. A language server that must match the project's toolchain (such as
   rust-analyzer with rustc) comes from the project image instead.
3. **Editor configuration**: `init.lua` and `nvim-pack-lock.json`, using Neovim's built-in plugin
   manager (`vim.pack`). All plugins load at startup; they are few: appearance, syntax highlighting
   (nvim-treesitter, whose pinned revision also pins its parsers) and fuzzy finding (fzf-lua).
   Language support uses Neovim's built-in LSP client (`vim.lsp.config` / `vim.lsp.enable`).

## Open questions

- **Where the editor layer is built on macOS and Windows**: containers need a Linux build, but macOS
  hosts hold Darwin builds and Windows has no Nix. A candidate that works the same on every system:
  build the flake inside a Nix container into a Docker volume holding `/nix`, and mount that volume
  read-only into project containers (on Linux hosts this duplicates the host's store).
- **Plugins added per project**: `vim.pack` keeps one lock file in the configuration directory; how
  project-specific plugins get their own lock is for the container plugin to decide.
