-- Entry point. Load order matters and is kept explicit here.
if vim.fn.has("nvim-0.12") == 0 then
  vim.api.nvim_echo({ { "This config needs Neovim 0.12 or newer.\n", "ErrorMsg" } }, true, {})
  return
end

vim.loader.enable()

-- Leaders must exist before any plugin spec creates a mapping.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("amir.trust") -- first: decides what is allowed to run at all
require("amir.options")
require("amir.diagnostics")
require("amir.lazy")
require("amir.themes").load() -- saved choice, else the default in lua/amir/user.lua
require("amir.keymaps")
require("amir.autocmds")
