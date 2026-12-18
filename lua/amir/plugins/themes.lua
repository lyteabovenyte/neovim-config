-- Extra themes load only when chosen (<leader>ut). The default theme is VS Code Dark.
-- Names such as solarized-light come from the colors/ folder of this config.
return {
  { "Mofiqul/vscode.nvim", lazy = true, opts = { italic_comments = true, underline_links = true } },
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
  { "ellisonleao/gruvbox.nvim", lazy = true },
  { "EdenEast/nightfox.nvim", lazy = true },
  { "navarasu/onedark.nvim", lazy = true },
  { "sainnhe/everforest", lazy = true },
  { "sainnhe/gruvbox-material", lazy = true },
  { "olimorris/onedarkpro.nvim", lazy = true }, -- One Light
  { "maxmx03/solarized.nvim", lazy = true }, -- Solarized and Selenized, light and dark
  { "lifepillar/vim-solarized8", lazy = true }, -- the classic, colour-accurate port
  {
    "mcchrish/zenbones.nvim", -- calm, low-contrast; compat mode avoids the lush dependency
    lazy = true,
    init = function()
      vim.g.zenbones_compat = 1
      vim.g.seoulbones_compat = 1
    end,
  },
  {
    "f-person/auto-dark-mode.nvim", -- follow the macOS light / dark setting (off by default)
    cond = require("amir.user").follow_system,
    lazy = false,
    opts = {
      set_dark_mode = function()
        require("amir.themes").follow("dark")
      end,
      set_light_mode = function()
        require("amir.themes").follow("light")
      end,
    },
  },
}
