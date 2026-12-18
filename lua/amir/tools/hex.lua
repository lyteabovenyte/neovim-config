-- :Hex [file]   read-only hex view (xxd)
-- :Hex! [file]  writable; edit the HEX columns, :w patches the file
-- The ASCII column is ignored on write. The first write keeps <file>.orig.
local M = {}
local LIMIT = 16 * 1024 * 1024

local function write(buf, path)
  local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local out = vim.system({ "xxd", "-r" }, { stdin = text }):wait()
  if out.code ~= 0 then
    return vim.notify("xxd -r failed: " .. (out.stderr or ""), vim.log.levels.ERROR)
  end
  local data = out.stdout or ""
  local size = vim.uv.fs_stat(path).size
  if #data ~= size and vim.v.cmdbang == 0 then
    return vim.notify(("Size would change (%d -> %d bytes). Use :w! if intended."):format(size, #data), vim.log.levels.ERROR)
  end
  if not vim.uv.fs_stat(path .. ".orig") then
    assert(vim.uv.fs_copyfile(path, path .. ".orig"))
  end
  local f = assert(io.open(path, "wb"))
  f:write(data)
  f:close()
  vim.bo[buf].modified = false
  vim.notify(("Wrote %d bytes to %s"):format(#data, path))
end

function M.open(path, writable)
  path = vim.fn.fnamemodify(path ~= "" and path or vim.api.nvim_buf_get_name(0), ":p")
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" then
    return vim.notify("Not a file: " .. path, vim.log.levels.WARN)
  end
  if stat.size > LIMIT then
    return vim.notify("File exceeds 16 MiB; use a dedicated hex editor", vim.log.levels.WARN)
  end
  if vim.fn.executable("xxd") == 0 then
    return vim.notify("xxd is not installed", vim.log.levels.WARN)
  end
  local out = vim.system({ "xxd", path }, { text = true }):wait()
  if out.code ~= 0 then
    return vim.notify(out.stderr, vim.log.levels.ERROR)
  end

  local name = "hex://" .. path
  local old = vim.fn.bufnr("^" .. vim.fn.escape(name, "[]*?\\.$~^") .. "$")
  if old ~= -1 then
    if vim.bo[old].modified then
      return vim.cmd.sbuffer(old)
    end
    vim.api.nvim_buf_delete(old, { force = true })
  end
  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_name(buf, name)
  vim.bo[buf].swapfile = false
  vim.bo[buf].undolevels = -1
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(vim.trim(out.stdout), "\n"))
  vim.bo[buf].undolevels = vim.o.undolevels
  vim.bo[buf].buftype = writable and "acwrite" or "nofile"
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = writable
  vim.bo[buf].filetype = "xxd"
  if writable then
    vim.api.nvim_create_autocmd("BufWriteCmd", {
      buffer = buf,
      callback = function()
        write(buf, path)
      end,
    })
  end
  vim.api.nvim_set_current_buf(buf)
end

function M.setup()
  vim.api.nvim_create_user_command("Hex", function(o)
    M.open(o.args, o.bang)
  end, { bang = true, nargs = "?", complete = "file", desc = "Hex view (! = writable)" })
end

return M
