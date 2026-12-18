-- :checkhealth amir
local M = {}
local util = require("amir.util")

local function need(names, why, level)
  local found = util.first_exe(names)
  if found then
    vim.health.ok(names[1] .. ": " .. found)
  else
    vim.health[level or "warn"](names[1] .. " not found (" .. why .. ")")
  end
end

function M.check()
  vim.health.start("amir: core")
  if vim.g.untrusted then
    vim.health.warn("untrusted mode is active")
  end
  need({ "git" }, "plugin installation", "error")
  need({ "rg" }, "project grep", "error")
  need({ "fzf" }, "pickers", "error")
  need({ "fd", "fdfind" }, "faster file listing")
  need({ "curl" }, "parser and binary downloads", "error")
  need({ "tree-sitter" }, "parser builds; needs 0.26.1+")
  need({ "cc", "gcc", "clang" }, "parser builds", "error")

  vim.health.start("amir: language servers")
  need({ "clangd" }, "C/C++")
  need({ "rust-analyzer" }, "Rust: rustup component add rust-analyzer")
  need({ "ty", "basedpyright-langserver" }, "Python types")
  need({ "ruff" }, "Python lint and format")
  need({ "bash-language-server" }, "shell")
  need({ "lua-language-server" }, "Lua")
  need({ "asm-lsp" }, "assembly hover and completion")

  vim.health.start("amir: Rust tools")
  need({ "cargo" }, "Rust: install rustup")
  need({ "taplo" }, "TOML language server")
  need({ "codelldb" }, "better Rust debugging: :MasonInstall codelldb")
  for _, tool in ipairs({ "nextest", "audit", "deny", "expand", "llvm-cov", "asm", "fuzz", "outdated", "geiger" }) do
    need({ "cargo-" .. tool }, "optional cargo subcommand")
  end
  need({ "bacon" }, "optional background checker")
  need({ "samply" }, "optional profiler")

  vim.health.start("amir: formatters and linters")
  need({ "clang-format" }, "C/C++ formatting")
  need({ "rustfmt" }, "Rust formatting")
  need({ "stylua" }, "Lua formatting")
  need({ "shfmt" }, "shell formatting")
  need({ "shellcheck" }, "shell diagnostics")

  vim.health.start("amir: debugging and binary tools")
  if util.lldb_dap() then
    vim.health.ok("lldb-dap: " .. util.lldb_dap())
  else
    vim.health.warn("lldb-dap not found (C/C++/Rust debugging with LLDB)")
  end
  need({ "gdb" }, "GDB DAP needs 14.1+; optional on macOS")
  need({ "debugpy-adapter" }, "Python debugging; or `python3 -m debugpy`")
  need({ "cmake" }, "CMake tasks")
  need({ "xxd" }, ":Hex")
  need({ "objdump", "llvm-objdump" }, ":Disasm")
  need({ "readelf", "otool" }, ":BinInfo")
  need({ "r2" }, "optional :R2")
  need({ "lazygit" }, "optional <leader>gg")
  if require("amir.user").icons then
    vim.health.info("Icons are on: select a Nerd Font in your terminal, or set icons = false in lua/amir/user.lua")
  end
end

return M
