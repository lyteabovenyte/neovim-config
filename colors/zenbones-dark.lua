require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/zenbones.*") -- a nested :colorscheme is ignored by Neovim
