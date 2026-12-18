local user = require("amir.user")

local function dashboard_keys()
  local function key(k, desc, action)
    return { key = k, desc = desc, action = action, icon = user.icons and "󰅂 " or "> " }
  end
  return {
    key("f", "Find file", ":FzfLua files"),
    key("g", "Grep project", ":FzfLua live_grep"),
    key("r", "Recent files", ":FzfLua oldfiles"),
    key("s", "Restore session", ":lua require('amir.tools.session').load()"),
    key("n", "New file", ":enew"),
    key("k", "Keymaps", ":FzfLua keymaps"),
    key("p", "Plugins", ":Lazy"),
    key("q", "Quit", ":qa"),
  }
end

return {
  {
    "folke/tokyonight.nvim",
    lazy = true, -- loaded when chosen; the startup theme is applied from init.lua
    opts = { styles = { sidebars = "dark", floats = "dark" } },
  },
  {
    "folke/snacks.nvim", -- start page, indent scope, smooth scroll, notifications, zen
    lazy = false,
    priority = 950,
    opts = {
      bigfile = { enabled = true },
      quickfile = { enabled = true },
      input = { enabled = true },
      notifier = { enabled = true, timeout = 3000 },
      statuscolumn = { enabled = true },
      words = { enabled = true },
      scroll = { enabled = user.smooth_scroll },
      indent = { enabled = true, animate = { enabled = user.animations } },
      lazygit = {},
      zen = {},
      dashboard = {
        preset = {
          header = "N E O V I M\nrust · systems · security",
          keys = dashboard_keys(),
        },
        sections = {
          { section = "header" },
          { section = "keys", gap = 1, padding = 1 },
          { section = "startup" },
        },
      },
    },
    init = function()
      -- The start page is an unlisted buffer, which gets no key menu by default.
      vim.api.nvim_create_autocmd("User", {
        pattern = "SnacksDashboardOpened",
        callback = function()
          vim.schedule(function()
            if _G.MiniClue then
              MiniClue.ensure_buf_triggers()
            end
          end)
        end,
      })
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = function()
      local function recording()
        local reg = vim.fn.reg_recording()
        return reg == "" and "" or ("recording @" .. reg)
      end
      return {
        options = {
          theme = "auto",
          globalstatus = true,
          icons_enabled = user.icons,
          section_separators = user.icons and { left = "", right = "" } or "",
          component_separators = "│",
          disabled_filetypes = { statusline = { "snacks_dashboard" } },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff" },
          lualine_c = { "diagnostics", { "filename", path = 1 } },
          lualine_x = { recording, "searchcount", "lsp_status" },
          lualine_y = { "filetype", "progress" },
          lualine_z = { "location" },
        },
      }
    end,
  },
  {
    "Bekaboo/dropbar.nvim", -- breadcrumbs: file > module > function
    opts = {
      bar = {
        -- Real files only: no breadcrumbs on terminals, sidebars or popups.
        enable = function(buf, win)
          return vim.api.nvim_buf_is_valid(buf)
            and vim.api.nvim_win_is_valid(win)
            and vim.bo[buf].buftype == ""
            and vim.api.nvim_buf_get_name(buf) ~= ""
            and vim.api.nvim_win_get_config(win).relative == ""
            and not vim.g.amir_clean
        end,
      },
    },
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      {
        "<leader>;",
        function()
          require("dropbar.api").pick()
        end,
        desc = "Pick from breadcrumbs",
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter-context", -- keeps the enclosing signature visible
    event = { "BufReadPost", "BufNewFile" },
    opts = { max_lines = 4, multiline_threshold = 1 },
    keys = {
      {
        "[x",
        function()
          require("treesitter-context").go_to_context(vim.v.count1)
        end,
        desc = "Up to context",
      },
      { "<leader>uc", "<cmd>TSContext toggle<cr>", desc = "Toggle sticky context" },
    },
  },
  {
    "HiPhish/rainbow-delimiters.nvim",
    submodules = false, -- only test fixtures, hosted elsewhere and not needed
    event = { "BufReadPost", "BufNewFile" },
    init = function()
      vim.g.rainbow_delimiters = {
        condition = function(buf)
          return vim.api.nvim_buf_line_count(buf) < 10000
        end,
      }
    end,
  },
  {
    "sphamba/smear-cursor.nvim", -- the cursor glides while you type
    cond = user.smooth_typing,
    event = "VeryLazy",
    config = function()
      -- smear-cursor draws a thin vertical bar in Insert mode and has no underline
      -- option. Load a copy of its shape rule that treats Insert like Replace mode,
      -- which draws a bar along the bottom of the cell, matching the underline cursor.
      local function underline_in_insert()
        local path = vim.api.nvim_get_runtime_file("lua/smear_cursor/animation.lua", false)[1]
        local file = path and io.open(path, "r")
        if not file then
          return false
        end
        local text = file:read("*a")
        file:close()
        local old = 'return vim.api.nvim_get_mode().mode == "R" and config.horizontal_bar_cursor_replace_mode'
        local new = 'local m = vim.api.nvim_get_mode().mode; return (m == "R" or m == "i") and config.horizontal_bar_cursor_replace_mode'
        local from, to = text:find(old, 1, true)
        if not from then
          return false
        end
        local chunk = loadstring(text:sub(1, from - 1) .. new .. text:sub(to + 1), "@" .. path)
        if not chunk then
          return false
        end
        package.loaded["smear_cursor.animation"] = chunk()
        return true
      end

      -- If a plugin update changes that code, fall back to no glide rather than a bar.
      local underline = underline_in_insert()
      local smear = require("smear_cursor")
      smear.setup({
        enabled = false,
        smear_insert_mode = underline,
        vertical_bar_cursor_insert_mode = false,
        smear_between_buffers = false,
        smear_terminal_mode = false,
        stiffness_insert_mode = 0.8,
        trailing_stiffness_insert_mode = 0.8,
        damping_insert_mode = 0.95,
      })
      -- Insert mode only: no trail across the screen on Page Up / Page Down or jumps.
      vim.api.nvim_create_autocmd("ModeChanged", {
        group = vim.api.nvim_create_augroup("amir_smear", { clear = true }),
        callback = function()
          smear.enabled = underline and vim.fn.mode():sub(1, 1) == "i"
        end,
      })
    end,
  },
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    priority = 900,
    opts = { preset = "modern" },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    opts = {},
  },
  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeFindFile" },
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "Explorer" },
      { "<leader>E", "<cmd>NvimTreeFindFile<cr>", desc = "Show this file in explorer" },
    },
    opts = {
      hijack_netrw = false, -- directories belong to oil
      hijack_directories = { enable = false },
      update_focused_file = { enable = true },
      view = { width = 30 },
      git = { enable = not vim.g.untrusted },
      filters = { dotfiles = false, git_ignored = false },
      renderer = {
        group_empty = true,
        root_folder_label = ":t",
        indent_markers = { enable = true },
        icons = {
          show = { file = user.icons, folder = user.icons, git = true },
          glyphs = {
            git = { unstaged = "M", staged = "S", unmerged = "!", renamed = "R", untracked = "?", deleted = "D", ignored = "I" },
          },
        },
      },
    },
  },
  {
    "stevearc/aerial.nvim",
    cmd = { "AerialToggle", "AerialOpen", "AerialNavToggle" },
    keys = {
      { "<leader>o", "<cmd>AerialToggle!<cr>", desc = "Outline" },
      { "<leader>O", "<cmd>AerialNavToggle<cr>", desc = "Outline navigator" },
    },
    opts = {
      backends = { "lsp", "treesitter", "markdown", "man" },
      layout = { default_direction = "right", min_width = 30, placement = "edge" },
      attach_mode = "global",
      nerd_font = user.icons,
      show_guides = true,
    },
  },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = { modes = { search = { enabled = false } } },
    keys = {
      {
        "s",
        function()
          require("flash").jump()
        end,
        mode = { "n", "x", "o" },
        desc = "Jump anywhere",
      },
      {
        "S",
        function()
          require("flash").treesitter()
        end,
        mode = { "n", "o" },
        desc = "Select syntax node",
      },
    },
  },
}
