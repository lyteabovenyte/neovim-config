local user = require("amir.user")

local function clues()
  local clue = require("mini.clue")
  local triggers = {
    { mode = "i", keys = "<C-x>" },
    { mode = "i", keys = "<C-r>" },
    { mode = "c", keys = "<C-r>" },
    { mode = "n", keys = "<C-w>" },
  }
  for _, keys in ipairs({ "<Leader>", "g", "z", "[", "]", "'", "`", '"' }) do
    triggers[#triggers + 1] = { mode = "n", keys = keys }
    triggers[#triggers + 1] = { mode = "x", keys = keys }
  end
  local groups = {}
  for keys, desc in pairs({
    b = "buffer",
    c = "code",
    d = "debug",
    f = "find",
    g = "git",
    h = "hunk",
    i = "inspect binary",
    m = "pin",
    n = "notes",
    q = "quit / session",
    r = "run",
    t = "terminal",
    u = "toggle",
    w = "window",
    ["<Tab>"] = "workspaces",
    R = "rust",
    s = "search / replace",
    T = "test",
    x = "diagnostics",
  }) do
    groups[#groups + 1] = { mode = "n", keys = "<Leader>" .. keys, desc = "+" .. desc }
  end
  clue.setup({
    triggers = triggers,
    clues = {
      groups,
      clue.gen_clues.builtin_completion(),
      clue.gen_clues.g(),
      clue.gen_clues.marks(),
      clue.gen_clues.registers(),
      clue.gen_clues.windows(),
      clue.gen_clues.z(),
      clue.gen_clues.square_brackets(),
    },
    window = { delay = 200, config = { width = "auto" } },
  })
end

return {
  {
    "nvim-mini/mini.nvim",
    lazy = false,
    priority = 900, -- after the colorscheme, before anything that wants icons
    config = function()
      require("mini.icons").setup({ style = user.icons and "glyph" or "ascii" })
      if user.icons then
        MiniIcons.mock_nvim_web_devicons()
      end
      require("mini.misc").setup()
      require("mini.pairs").setup()
      require("mini.surround").setup({
        mappings = { add = "gsa", delete = "gsd", replace = "gsr", find = "gsf", find_left = "gsF", highlight = "gsh" },
      })
      local hi = require("mini.hipatterns")
      local function word(w, group)
        return { pattern = "%f[%w]()" .. w .. "()%f[%W]", group = group }
      end
      hi.setup({
        highlighters = {
          fixme = word("FIXME", "MiniHipatternsFixme"),
          hack = word("HACK", "MiniHipatternsHack"),
          xxx = word("XXX", "MiniHipatternsHack"),
          todo = word("TODO", "MiniHipatternsTodo"),
          note = word("NOTE", "MiniHipatternsNote"),
          hex_color = hi.gen_highlighter.hex_color(),
        },
      })
      clues()
    end,
  },
}
