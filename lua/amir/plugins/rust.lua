local trusted = not vim.g.untrusted

return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    cond = trusted,
    lazy = false, -- already lazy by filetype internally
    init = function()
      vim.g.rustaceanvim = {
        server = {
          on_attach = function(_, buf)
            vim.lsp.inlay_hint.enable(true, { bufnr = buf }) -- types inline; <leader>uh toggles
          end,
          default_settings = {
            ["rust-analyzer"] = {
              check = { command = vim.fn.executable("cargo-clippy") == 1 and "clippy" or "check" },
              procMacro = { enable = true },
            },
          },
        },
        dap = {
          -- CodeLLDB shows Rust types best; plain lldb-dap is the fallback.
          adapter = function()
            local util = require("amir.util")
            local codelldb = util.first_exe({ "codelldb" })
            if codelldb then
              return {
                type = "server",
                port = "${port}",
                executable = { command = codelldb, args = { "--port", "${port}" } },
              }
            end
            local lldb = util.lldb_dap()
            return lldb and { type = "executable", command = lldb, name = "lldb" } or false
          end,
        },
      }
      -- TOML checking and completion for Cargo.toml and friends.
      if trusted and vim.fn.executable("taplo") == 1 then
        vim.lsp.enable("taplo")
      end
    end,
  },
  {
    "saecki/crates.nvim", -- crate versions, features and updates inside Cargo.toml
    cond = trusted,
    event = "BufRead Cargo.toml",
    opts = {
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },
}
