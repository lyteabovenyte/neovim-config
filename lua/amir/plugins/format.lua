-- Format on save only where the project says how it wants to be formatted. This
-- avoids large unrelated diffs while auditing other people's code.
local markers = {
  c = { ".clang-format", "_clang-format" },
  cpp = { ".clang-format", "_clang-format" },
  rust = { "Cargo.toml", "rustfmt.toml", ".rustfmt.toml" },
  python = { "ruff.toml", ".ruff.toml", "pyproject.toml" },
  lua = { "stylua.toml", ".stylua.toml" },
  sh = { ".editorconfig" },
  bash = { ".editorconfig" },
}

return {
  {
    "stevearc/conform.nvim",
    cond = not vim.g.untrusted,
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "x" },
        desc = "Format",
      },
      {
        "<leader>uf",
        function()
          vim.g.autoformat = vim.g.autoformat == false
          vim.notify("Format on save: " .. (vim.g.autoformat and "on" or "off"))
        end,
        desc = "Toggle format on save",
      },
    },
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        rust = { "rustfmt" },
        python = { "ruff_format" },
        lua = { "stylua" },
        sh = { "shfmt" },
        bash = { "shfmt" },
      },
      format_on_save = function(buf)
        local wanted = markers[vim.bo[buf].filetype]
        if vim.g.autoformat == false or not wanted or not vim.fs.root(buf, wanted) then
          return
        end
        return { timeout_ms = 2000, lsp_format = "never" }
      end,
    },
  },
}
