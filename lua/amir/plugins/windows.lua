local user = require("amir.user")

local function splits(fn)
  return function()
    require("smart-splits")[fn]()
  end
end

local function barbar(cmd)
  return "<cmd>" .. cmd .. "<cr>"
end

return {
  {
    "romgrk/barbar.nvim", -- file tabs: reorder, pin, jump by letter
    event = "VeryLazy",
    init = function()
      vim.g.barbar_auto_setup = false
    end,
    config = function()
      require("barbar").setup({
        animation = user.animations,
        auto_hide = false,
        tabpages = true,
        focus_on_close = "previous",
        icons = {
          filetype = { enabled = user.icons },
          buffer_index = true,
          pinned = { button = user.icons and "󰐃" or "P", filename = true },
          button = user.icons and "󰅖" or "x",
          separator = { left = "▎", right = "" },
          modified = { button = "●" },
        },
        sidebar_filetypes = {
          NvimTree = true,
          aerial = { event = "BufWinLeave", text = "Outline" },
        },
      })
    end,
    keys = function()
      local keys = {
        { "<S-h>", barbar("BufferPrevious"), desc = "Previous file tab" },
        { "<S-l>", barbar("BufferNext"), desc = "Next file tab" },
        { "<A-,>", barbar("BufferMovePrevious"), desc = "Move tab left" },
        { "<A-.>", barbar("BufferMoveNext"), desc = "Move tab right" },
        { "<leader>bj", barbar("BufferPick"), desc = "Jump to tab by letter" },
        { "<leader>bx", barbar("BufferPickDelete"), desc = "Close tab by letter" },
        { "<leader>bp", barbar("BufferPin"), desc = "Pin tab" },
        { "<leader>bd", barbar("BufferClose"), desc = "Close tab, keep layout" },
        { "<leader>bo", barbar("BufferCloseAllButCurrentOrPinned"), desc = "Close other tabs (keep pinned)" },
        { "<leader>bh", barbar("BufferCloseBuffersLeft"), desc = "Close tabs to the left" },
        { "<leader>bl", barbar("BufferCloseBuffersRight"), desc = "Close tabs to the right" },
        { "<leader>bs", barbar("BufferOrderByDirectory"), desc = "Sort tabs by folder" },
      }
      for i = 1, 9 do
        keys[#keys + 1] = { "<A-" .. i .. ">", barbar("BufferGoto " .. i), desc = "File tab " .. i }
      end
      return keys
    end,
  },
  {
    "tiagovla/scope.nvim", -- each tab page (workspace) keeps its own file tabs
    event = "VeryLazy",
    opts = {},
  },
  {
    "mrjones2014/smart-splits.nvim", -- move, resize and swap windows (tmux aware)
    lazy = false,
    opts = {},
    keys = {
      { "<C-h>", splits("move_cursor_left"), desc = "Window left" },
      { "<C-j>", splits("move_cursor_down"), desc = "Window down" },
      { "<C-k>", splits("move_cursor_up"), desc = "Window up" },
      { "<C-l>", splits("move_cursor_right"), desc = "Window right" },
      { "<A-Left>", splits("resize_left"), desc = "Resize left" },
      { "<A-Down>", splits("resize_down"), desc = "Resize down" },
      { "<A-Up>", splits("resize_up"), desc = "Resize up" },
      { "<A-Right>", splits("resize_right"), desc = "Resize right" },
      { "<leader>wh", splits("swap_buf_left"), desc = "Swap with left window" },
      { "<leader>wj", splits("swap_buf_down"), desc = "Swap with window below" },
      { "<leader>wk", splits("swap_buf_up"), desc = "Swap with window above" },
      { "<leader>wl", splits("swap_buf_right"), desc = "Swap with right window" },
    },
  },
}
