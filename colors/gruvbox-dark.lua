require("lazy").load({ plugins = { "gruvbox.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/gruvbox.*") -- a nested :colorscheme is ignored by Neovim
