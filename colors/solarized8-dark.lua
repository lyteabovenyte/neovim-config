require("lazy").load({ plugins = { "vim-solarized8" } })
vim.o.background = "dark"
vim.cmd("runtime colors/solarized8.*") -- a nested :colorscheme is ignored by Neovim
