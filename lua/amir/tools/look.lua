-- Appearance switches: clean mode, transparent background, cheat sheet.
local M = {}
local state_dir = vim.fn.stdpath("state")

-- Clean mode: hide line numbers, signs, tab bar, breadcrumbs, guides and sticky
-- context so only the text and the status line remain. The layout stays.
local saved
function M.clean()
  if saved then
    for name, value in pairs(saved) do
      vim.o[name] = value
    end
    saved = nil
    vim.g.amir_clean = false
    pcall(vim.cmd, "TSContext enable")
    if _G.Snacks then
      Snacks.indent.enable()
    end
    vim.cmd("redrawstatus!")
    return
  end
  saved = {}
  for name, value in pairs({
    number = false,
    relativenumber = false,
    signcolumn = "no",
    showtabline = 0,
    list = false,
    statuscolumn = "",
    cursorline = false,
  }) do
    saved[name] = vim.o[name]
    vim.o[name] = value
  end
  vim.g.amir_clean = true
  pcall(vim.cmd, "TSContext disable")
  if _G.Snacks then
    Snacks.indent.disable()
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    vim.wo[win].winbar = ""
  end
end

-- Transparent background: the terminal's own background (and blur) shows through.
local groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "SignColumn",
  "EndOfBuffer",
  "FoldColumn",
  "NvimTreeNormal",
  "NvimTreeNormalNC",
  "NvimTreeEndOfBuffer",
  "NvimTreeWinSeparator",
  "WinSeparator",
  "AerialNormal",
}

local function clear_backgrounds()
  for _, name in ipairs(groups) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    if next(hl) then
      hl.bg, hl.ctermbg = nil, nil
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
end

local function transparent_wanted()
  local ok, lines = pcall(vim.fn.readfile, state_dir .. "/transparent")
  return ok and lines[1] == "on"
end

function M.transparent()
  local on = not transparent_wanted()
  vim.fn.writefile({ on and "on" or "off" }, state_dir .. "/transparent")
  if on then
    clear_backgrounds()
  else
    require("amir.themes").apply(require("amir.themes").current or "habamax")
  end
  vim.notify("Transparent background: " .. (on and "on" or "off"))
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("amir_look", { clear = true }),
    callback = function()
      if transparent_wanted() then
        clear_backgrounds()
      end
    end,
  })
  if transparent_wanted() then
    vim.schedule(clear_backgrounds)
  end
end

-- Cheat sheet: every key in one searchable page.
function M.keys()
  Snacks.win({
    file = vim.fn.stdpath("config") .. "/docs/keys.md",
    width = 0.7,
    height = 0.85,
    border = "rounded",
    title = " Keys ",
    title_pos = "center",
    ft = "markdown",
    bo = { modifiable = false },
    wo = { wrap = false, conceallevel = 2, number = false, relativenumber = false, signcolumn = "no" },
    keys = { q = "close", ["<Esc>"] = "close" },
  })
end

return M
