require("lazy").load({ plugins = { "everforest" } })
vim.o.background = "light"
vim.cmd("runtime colors/everforest.*") -- a nested :colorscheme is ignored by Neovim
