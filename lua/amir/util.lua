local M = {}

--- First executable from a list of names, or nil.
function M.first_exe(names)
  for _, name in ipairs(names) do
    if vim.fn.executable(name) == 1 then
      return vim.fn.exepath(name)
    end
  end
end

--- lldb-dap has a different name or location on each platform.
function M.lldb_dap()
  local names = { "lldb-dap" }
  for v = 25, 18, -1 do
    names[#names + 1] = "lldb-dap-" .. v -- Debian / Ubuntu packages
  end
  local found = M.first_exe(names)
  if found then
    return found
  end
  local brew = "/opt/homebrew/opt/llvm/bin/lldb-dap"
  if vim.fn.executable(brew) == 1 then
    return brew
  end
  if vim.fn.has("mac") == 1 and vim.fn.executable("xcrun") == 1 then
    local out = vim.system({ "xcrun", "-f", "lldb-dap" }, { text = true }):wait()
    if out.code == 0 then
      return vim.trim(out.stdout)
    end
  end
end

--- Interpreter of the project being worked on (not the one running debugpy).
function M.project_python()
  if vim.env.VIRTUAL_ENV then
    return vim.env.VIRTUAL_ENV .. "/bin/python"
  end
  local root = vim.fs.root(0, { ".venv", "pyproject.toml", ".git" }) or vim.fn.getcwd()
  local local_python = root .. "/.venv/bin/python"
  if vim.fn.executable(local_python) == 1 then
    return local_python
  end
  return M.first_exe({ "python3", "python" }) or "python3"
end

function M.project_root()
  return vim.fs.root(0, { ".git" }) or vim.fn.getcwd()
end

function M.apple_silicon()
  local u = vim.uv.os_uname()
  return u.sysname == "Darwin" and u.machine == "arm64"
end

--- Read-only-ish output buffer in a split.
function M.scratch(name, lines, ft)
  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  pcall(vim.api.nvim_buf_set_name, buf, name .. " [" .. buf .. "]")
  vim.bo[buf].modified = false
  if ft then
    vim.bo[buf].filetype = ft
  end
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close" })
  return buf
end

return M
