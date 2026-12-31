# tm: ghq のリポジトリを選んで、その tmux セッションを開く（tm.sh）。
# writeShellApplication はビルド時に shellcheck をかけ、runtimeInputs だけを PATH に入れる。
{
  writeShellApplication,
  coreutils,
  fzf,
  ghq,
  tmux,
}:

writeShellApplication {
  name = "tm";
  runtimeInputs = [
    coreutils
    fzf
    ghq
    tmux
  ];
  text = builtins.readFile ./tm.sh;
}
