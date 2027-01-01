-- rustc と版を合わせるため、プロジェクトのイメージ（rustup component add rust-analyzer）のものを使う
return {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
}
