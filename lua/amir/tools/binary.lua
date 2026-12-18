-- Static inspection through external tools. The target is never executed
-- (which is why `ldd` is not used here).
local M = {}
local util = require("amir.util")

local function target(arg)
  local path = (arg and arg ~= "") and arg or vim.api.nvim_buf_get_name(0)
  path = vim.fn.fnamemodify((path:gsub("^hex://", "")), ":p")
  if not vim.uv.fs_stat(path) or vim.fn.isdirectory(path) == 1 then
    path = vim.fn.input("Binary: ", vim.fn.getcwd() .. "/", "file")
  end
  return vim.uv.fs_stat(path) and path or nil
end

local function show(title, cmd, ft)
  vim.system(cmd, { text = true }, function(out)
    vim.schedule(function()
      local text = (out.stdout or "") .. (out.stderr or "")
      util.scratch(title, vim.split(text, "\n"), ft)
    end)
  end)
end

local function missing(what)
  vim.notify(what .. " is not installed", vim.log.levels.WARN)
end

function M.info(arg)
  local path = target(type(arg) == "string" and arg or nil)
  if not path then
    return
  end
  local head = assert(io.open(path, "rb"))
  local magic = head:read(4)
  head:close()
  if magic == "\127ELF" and vim.fn.executable("readelf") == 1 then
    show("readelf", { "readelf", "-W", "-h", "-l", "-S", "-d", path })
  elseif vim.fn.executable("otool") == 1 and magic ~= "\127ELF" then
    show("otool", { "otool", "-h", "-l", "-L", path })
  elseif vim.fn.executable("rabin2") == 1 then
    show("rabin2", { "rabin2", "-I", "-S", "-l", path })
  else
    missing("readelf / otool / rabin2")
  end
end

--- :Disasm [file] [symbol]
function M.disasm(path_arg, symbol)
  local path = target(type(path_arg) == "string" and path_arg or nil)
  local objdump = util.first_exe({ "objdump", "llvm-objdump" })
  if not path then
    return
  end
  if not objdump then
    return missing("objdump")
  end
  local version = vim.system({ objdump, "--version" }, { text = true }):wait().stdout or ""
  local llvm = version:find("LLVM") ~= nil
  local cmd = { objdump, "-C", "-d" }
  -- Mach-O C symbols carry a leading underscore.
  if symbol and symbol ~= "" and symbol:sub(1, 1) ~= "_" then
    local f = assert(io.open(path, "rb"))
    local magic = f:read(4)
    f:close()
    if magic == "\207\250\237\254" or magic == "\202\254\186\190" then
      symbol = "_" .. symbol
    end
  end
  if symbol and symbol ~= "" then
    cmd[#cmd] = (llvm and "--disassemble-symbols=" or "--disassemble=") .. symbol
  end
  -- Intel syntax applies to x86 only; other targets reject the option.
  local probe = vim.system({ objdump, "-f", path }, { text = true }):wait().stdout or ""
  if probe:find("x86") or probe:find("i386") then
    vim.list_extend(cmd, { "-M", "intel" })
  end
  cmd[#cmd + 1] = path
  show("disasm " .. vim.fs.basename(path), cmd, "asm")
end

function M.symbols()
  local path = target()
  if not path then
    return
  end
  if vim.fn.executable("nm") == 0 then
    return missing("nm")
  end
  show("nm", { "nm", "-C", path })
end

function M.strings()
  local path = target()
  if not path then
    return
  end
  if vim.fn.executable("strings") == 0 then
    return missing("strings")
  end
  show("strings", { "strings", "-a", "-t", "x", path })
end

function M.setup()
  vim.api.nvim_create_user_command("Disasm", function(o)
    M.disasm(o.fargs[1], o.fargs[2])
  end, { nargs = "*", complete = "file", desc = "Disassemble [file] [symbol]" })
  vim.api.nvim_create_user_command("BinInfo", function(o)
    M.info(o.args)
  end, { nargs = "?", complete = "file", desc = "ELF / Mach-O headers" })
end

return M
