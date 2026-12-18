require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/zenbones.*") -- a nested :colorscheme is ignored by Neovim
