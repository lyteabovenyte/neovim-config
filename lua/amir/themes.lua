-- Theme picker with live preview, light/dark flip, and a remembered choice.
local M = {}
local state = vim.fn.stdpath("state")

M.dark = {
  "tokyonight-night",
  "tokyonight-storm",
  "tokyonight-moon",
  "catppuccin-mocha",
  "catppuccin-macchiato",
  "catppuccin-frappe",
  "kanagawa-wave",
  "kanagawa-dragon",
  "rose-pine-main",
  "rose-pine-moon",
  "gruvbox-dark",
  "nightfox",
  "carbonfox",
  "nordfox",
  "onedark-dark",
  "everforest-dark",
  "vscode-dark",
  "solarized-dark",
  "selenized-dark",
  "solarized8-dark",
  "zenbones-dark",
  "seoulbones-dark",
  "gruvbox-material-dark",
}
M.light = {
  "solarized-light",
  "selenized-light",
  "solarized8-light",
  "tokyonight-day",
  "catppuccin-latte",
  "rose-pine-dawn",
  "kanagawa-lotus",
  "gruvbox-light",
  "dayfox",
  "dawnfox",
  "everforest-light",
  "onedark-light",
  "onelight",
  "vscode-light",
  "zenbones-light",
  "seoulbones-light",
  "gruvbox-material-light",
}

-- Counterpart for the light/dark flip.
local pairs_ = {
  ["tokyonight-night"] = "tokyonight-day",
  ["tokyonight-storm"] = "tokyonight-day",
  ["tokyonight-moon"] = "tokyonight-day",
  ["catppuccin-mocha"] = "catppuccin-latte",
  ["catppuccin-macchiato"] = "catppuccin-latte",
  ["catppuccin-frappe"] = "catppuccin-latte",
  ["kanagawa-wave"] = "kanagawa-lotus",
  ["kanagawa-dragon"] = "kanagawa-lotus",
  ["rose-pine-main"] = "rose-pine-dawn",
  ["rose-pine-moon"] = "rose-pine-dawn",
  ["gruvbox-dark"] = "gruvbox-light",
  ["nightfox"] = "dayfox",
  ["carbonfox"] = "dayfox",
  ["nordfox"] = "dawnfox",
  ["onedark-dark"] = "onedark-light",
  ["everforest-dark"] = "everforest-light",
  ["vscode-dark"] = "vscode-light",
  ["solarized-dark"] = "solarized-light",
  ["selenized-dark"] = "selenized-light",
  ["solarized8-dark"] = "solarized8-light",
  ["zenbones-dark"] = "zenbones-light",
  ["seoulbones-dark"] = "seoulbones-light",
  ["gruvbox-material-dark"] = "gruvbox-material-light",
  ["onelight"] = "onedark-dark",
}
for dark, light in pairs(vim.deepcopy(pairs_)) do
  pairs_[light] = pairs_[light] or dark
end

M.current = nil

local function read(name)
  local ok, lines = pcall(vim.fn.readfile, state .. "/" .. name)
  return ok and lines[1] or nil
end

function M.apply(name)
  if pcall(vim.cmd.colorscheme, name) then
    M.current = name
    return true
  end
  return false
end

--- Saved choice first, then lua/amir/user.lua, then a built-in theme.
function M.load()
  for _, name in ipairs({ read("theme") or "", require("amir.user").theme, "habamax" }) do
    if name ~= "" and M.apply(name) then
      return
    end
  end
end

local function remember(name)
  vim.fn.writefile({ name }, state .. "/theme")
end

local function names_to_hide(keep)
  -- fzf-lua lists every installed colour scheme; hide all that are not in `keep`.
  local all = vim.fn.getcompletion("", "color")
  local lazy = package.loaded["lazy.core.util"]
  if lazy and lazy.get_unloaded_rtp then
    for _, file in ipairs(vim.fn.globpath(table.concat(lazy.get_unloaded_rtp(""), ","), "colors/*", true, true)) do
      all[#all + 1] = vim.fn.fnamemodify(file, ":t:r")
    end
  end
  local wanted = {}
  for _, name in ipairs(keep) do
    wanted[name] = true
  end
  local patterns = {}
  for _, name in ipairs(all) do
    if not wanted[name] then
      patterns[#patterns + 1] = "^" .. vim.pesc(name) .. "$"
    end
  end
  return patterns
end

--- For auto-dark-mode: switch to the light or dark twin of the current theme.
function M.follow(mode)
  local current = M.current or require("amir.user").theme
  local is_dark = vim.tbl_contains(M.dark, current)
  if (mode == "dark") ~= is_dark then
    M.flip()
  end
end

function M.pick(which)
  local keep = which == "light" and M.light or vim.list_extend(vim.list_extend({}, M.dark), M.light)
  require("fzf-lua").colorschemes({
    ignore_patterns = names_to_hide(keep),
    winopts = { height = 0.6, width = 0.35 },
    actions = {
      ["enter"] = function(selected)
        if selected[1] and M.apply(selected[1]) then
          remember(selected[1])
          vim.notify("Theme: " .. selected[1])
        end
      end,
    },
  })
end

--- Switch between the light and dark version of the current theme family.
function M.flip()
  local current = M.current or read("theme") or require("amir.user").theme
  local other = pairs_[current]
  if not other then
    other = vim.o.background == "dark" and "solarized-light" or "tokyonight-night"
  end
  if M.apply(other) then
    remember(other)
    vim.notify("Theme: " .. other)
  end
end

return M
