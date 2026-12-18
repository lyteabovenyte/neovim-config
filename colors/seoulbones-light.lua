require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/seoulbones.*") -- a nested :colorscheme is ignored by Neovim
