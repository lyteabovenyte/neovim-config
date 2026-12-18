require("lazy").load({ plugins = { "gruvbox-material" } })
vim.o.background = "dark"
vim.cmd("runtime colors/gruvbox-material.*") -- a nested :colorscheme is ignored by Neovim
