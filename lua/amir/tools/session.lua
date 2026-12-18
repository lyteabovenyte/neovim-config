local M = {}

local function file()
  local dir = vim.fn.stdpath("state") .. "/sessions"
  vim.fn.mkdir(dir, "p")
  return dir .. "/" .. vim.fn.sha256(vim.fn.getcwd()):sub(1, 16) .. ".vim"
end

function M.save()
  vim.cmd("mksession! " .. vim.fn.fnameescape(file()))
  vim.notify("Session saved")
end

function M.load()
  if not vim.uv.fs_stat(file()) then
    return vim.notify("No session for this directory")
  end
  vim.cmd("source " .. vim.fn.fnameescape(file()))
end

return M
