require("lazy").load({ plugins = { "gruvbox.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/gruvbox.*") -- a nested :colorscheme is ignored by Neovim
