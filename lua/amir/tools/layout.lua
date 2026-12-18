-- IDE layout:  explorer | editor        | outline
--                       | terminal      |
local M = {}
local sidebars = { NvimTree = true, aerial = true }

local function sidebar_open()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if sidebars[vim.bo[vim.api.nvim_win_get_buf(win)].filetype] then
      return true
    end
  end
  return false
end

function M.close_sidebars()
  if package.loaded["nvim-tree"] then
    require("nvim-tree.api").tree.close()
  end
  if package.loaded["aerial"] then
    require("aerial").close_all()
  end
end

function M.ide()
  local terminal = require("amir.tools.terminal")
  if sidebar_open() or terminal.is_open() then
    M.close_sidebars()
    terminal.close()
    return
  end
  local editor = vim.api.nvim_get_current_win()
  -- Terminal first, so that the sidebars span the full height around it.
  terminal.toggle({ focus = false })
  require("nvim-tree.api").tree.toggle({ focus = false, find_file = true })
  if vim.o.columns >= 130 then
    require("aerial").open({ focus = false, direction = "right" })
  end
  vim.api.nvim_set_current_win(editor)
  vim.cmd.stopinsert()
end

return M
