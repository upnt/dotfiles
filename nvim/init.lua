-- Neovim の設定（docs/design.md）。プラグインは見た目、構文の色付け、あいまい検索だけにし、
-- Neovim 本体のプラグインマネージャ（vim.pack）で起動時にすべて読み込む。
-- 版は nvim-pack-lock.json で固定する（更新は docs/updating.md）。

vim.g.mapleader = " "
vim.g.maplocalleader = ","

vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.wrap = false

vim.pack.add({
  "https://github.com/loctvl842/monokai-pro.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
  "https://github.com/nvim-lualine/lualine.nvim",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/ibhagwan/fzf-lua",
})

-- 見た目（端末の alacritty と同じ Monokai Pro）
require("monokai-pro").setup({
  transparent_background = true,
  terminal_colors = true,
  devicons = true,
  filter = "pro",
  styles = {
    comment = { italic = true },
    keyword = { italic = true },
    type = { italic = true },
    storageclass = { italic = true },
    structure = { italic = true },
    parameter = { italic = true },
    annotation = { italic = true },
    tag_attribute = { italic = true },
  },
})
vim.cmd.colorscheme("monokai-pro")
require("lualine").setup({ options = { theme = "monokai-pro" } })

-- 構文の色付け。パーサの版は nvim-treesitter の版（ロックファイル）で決まる
require("nvim-treesitter").install({
  "bash", "bibtex", "c", "css", "cmake", "cpp", "cuda", "dockerfile", "fish",
  "git_config", "git_rebase", "gitattributes", "gitcommit", "gitignore", "gnuplot",
  "html", "javascript", "jsdoc", "json", "latex", "llvm", "lua", "luadoc", "luap", "luau",
  "make", "markdown", "powershell", "pymanifest", "python", "regex", "scss",
  "ssh_config", "svelte", "toml", "tsx", "typst", "vim", "vimdoc", "vue", "xml",
  "yaml",
})
vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    if pcall(vim.treesitter.start, args.buf) then
      vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- あいまい検索（キーは以前の AstroNvim と同じ）
local fzf = require("fzf-lua")
fzf.setup({})
vim.keymap.set("n", "<Leader>ff", fzf.files, { desc = "Find files" })
vim.keymap.set("n", "<Leader>fw", fzf.live_grep, { desc = "Find words" })
vim.keymap.set("n", "<Leader>fb", fzf.buffers, { desc = "Find buffers" })
vim.keymap.set("n", "<Leader>fo", fzf.oldfiles, { desc = "Find old files" })
vim.keymap.set("n", "<Leader>fh", fzf.helptags, { desc = "Find help" })

-- 言語サーバー（設定は lsp/<名前>.lua）。利用可能なコマンドだけを有効にする
for _, name in ipairs({
  "basedpyright", "lua_ls", "nixd", "ts_ls", "gopls", "clangd", "rust_analyzer", "bashls",
  "html", "cssls", "jsonls", "yamlls", "taplo", "marksman", "dockerls",
}) do
  if vim.fn.executable(vim.lsp.config[name].cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end
