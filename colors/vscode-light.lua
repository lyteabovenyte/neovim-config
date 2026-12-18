require("lazy").load({ plugins = { "vscode.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/vscode.*") -- a nested :colorscheme is ignored by Neovim
