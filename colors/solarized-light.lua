require("lazy").load({ plugins = { "solarized.nvim" } })
vim.o.background = "light"
require("solarized").setup({ palette = "solarized" })
vim.cmd("runtime colors/solarized.*") -- a nested :colorscheme is ignored by Neovim
