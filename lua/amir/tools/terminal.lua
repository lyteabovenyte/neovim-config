local M = {}
local term = { buf = nil, win = nil }

local function open_split()
  vim.cmd("botright " .. math.max(8, math.floor(vim.o.lines * 0.28)) .. "split")
end

function M.is_open()
  return term.win ~= nil and vim.api.nvim_win_is_valid(term.win)
end

function M.close()
  if M.is_open() then
    vim.api.nvim_win_hide(term.win)
  end
  term.win = nil
end

--- Bottom terminal. The shell keeps running while hidden.
function M.toggle(opts)
  if M.is_open() and not (opts and opts.focus == false) then
    return M.close()
  end
  local previous = vim.api.nvim_get_current_win()
  open_split()
  if term.buf and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_win_set_buf(0, term.buf)
  else
    vim.cmd("enew")
    term.buf = vim.api.nvim_get_current_buf()
    vim.fn.jobstart({ vim.o.shell }, { term = true })
    vim.bo[term.buf].buflisted = false
  end
  term.win = vim.api.nvim_get_current_win()
  vim.wo[term.win].winfixheight = true
  vim.wo[term.win].number = false
  vim.wo[term.win].relativenumber = false
  vim.wo[term.win].signcolumn = "no"
  vim.wo[term.win].cursorline = false
  if opts and opts.focus == false then
    vim.api.nvim_set_current_win(previous)
  else
    vim.cmd("startinsert")
  end
end

--- Floating terminal for one program; closes when the program exits.
function M.float(cmd)
  if vim.fn.executable(cmd[1]) == 0 then
    return vim.notify(cmd[1] .. " is not installed", vim.log.levels.WARN)
  end
  local width, height = math.floor(vim.o.columns * 0.9), math.floor(vim.o.lines * 0.85)
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2) - 1,
    style = "minimal",
  })
  vim.fn.jobstart(cmd, {
    term = true,
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
      vim.cmd.checktime()
    end,
  })
  vim.cmd("startinsert")
end

--- Run an argument list (no shell, so no quoting problems) in a new split.
function M.run(cmd, cwd)
  if vim.fn.executable(cmd[1]) == 0 then
    return vim.notify(cmd[1] .. " is not installed", vim.log.levels.WARN)
  end
  open_split()
  vim.cmd("enew")
  vim.fn.jobstart(cmd, { term = true, cwd = cwd })
  vim.cmd("startinsert")
end

return M
