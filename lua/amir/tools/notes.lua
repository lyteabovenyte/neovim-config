-- Investigation notes live under Neovim's data directory, never inside the target
-- repository, so they cannot be committed there by accident.
local M = {}
local util = require("amir.util")

local function file()
  local root = util.project_root()
  local dir = vim.fn.stdpath("data") .. "/notes"
  vim.fn.mkdir(dir, "p")
  return ("%s/%s-%s.md"):format(dir, vim.fs.basename(root), vim.fn.sha256(root):sub(1, 8)), root
end

function M.open()
  vim.cmd.split(vim.fn.fnameescape(file()))
end

--- Append "path:line" plus the code at that point.
function M.add()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return vim.notify("Buffer has no file name", vim.log.levels.WARN)
  end
  local mode = vim.fn.mode()
  local first, last = vim.fn.line("."), vim.fn.line(".")
  if mode == "v" or mode == "V" or mode == "\22" then
    first, last = vim.fn.line("v"), vim.fn.line(".")
    if first > last then
      first, last = last, first
    end
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  end
  local path, root = file()
  local rel = vim.fs.relpath(root, name) or name
  local note = vim.fn.input("Note: ")
  local lines = { "", ("## %s:%d  %s"):format(rel, first, note), "```" .. vim.bo.filetype }
  vim.list_extend(lines, vim.api.nvim_buf_get_lines(0, first - 1, last, false))
  lines[#lines + 1] = "```"
  vim.fn.writefile(lines, path, "a")
  vim.cmd.checktime()
end

function M.scratch()
  require("amir.util").scratch("scratch", { "" }, "markdown")
end

return M
