require("lazy").load({ plugins = { "vim-solarized8" } })
vim.o.background = "light"
vim.cmd("runtime colors/solarized8.*") -- a nested :colorscheme is ignored by Neovim
