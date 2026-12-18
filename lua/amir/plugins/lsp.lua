-- Server settings live in after/lsp/<name>.lua. Here we only decide what to enable.
local function on_attach(ev)
  local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
  end
  -- Buffer-local, so filetype plugins (Rust's own ]] and [[) do not win.
  map("]]", function()
    Snacks.words.jump(vim.v.count1, true)
  end, "Next reference")
  map("[[", function()
    Snacks.words.jump(-vim.v.count1, true)
  end, "Previous reference")
  map("gd", vim.lsp.buf.definition, "Definition")
  map("gD", vim.lsp.buf.declaration, "Declaration")
  map("<leader>cr", vim.lsp.buf.rename, "Rename")
  map("<leader>ca", vim.lsp.buf.code_action, "Code action")
  map("<leader>cR", vim.lsp.buf.references, "References to quickfix")
  map("<leader>ci", vim.lsp.buf.incoming_calls, "Incoming calls")
  map("<leader>co", vim.lsp.buf.outgoing_calls, "Outgoing calls")
  map("<leader>ct", function()
    vim.lsp.buf.typehierarchy("supertypes")
  end, "Supertypes")
  map("<leader>cT", function()
    vim.lsp.buf.typehierarchy("subtypes")
  end, "Subtypes")
  map("<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "LSP status")
  if client.name == "clangd" then
    map("<leader>cs", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source / header")
  end
  if client.name == "ruff" then
    client.server_capabilities.hoverProvider = false -- hover comes from the type server
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    cond = not vim.g.untrusted,
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "saghen/blink.cmp" }, -- registers completion capabilities
    config = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("amir_lsp", { clear = true }),
        callback = on_attach,
      })
      -- Exactly one Python type server: ty, else basedpyright.
      local python = vim.fn.executable("ty") == 1 and { "ty", "ty" } or { "basedpyright", "basedpyright-langserver" }
      local servers = {
        { "clangd", "clangd" },
        python,
        { "ruff", "ruff" },
        { "bashls", "bash-language-server" },
        { "lua_ls", "lua-language-server" },
        { "asm_lsp", "asm-lsp" },
        -- rust-analyzer is owned by rustaceanvim; do not enable it here.
      }
      for _, server in ipairs(servers) do
        if vim.fn.executable(server[2]) == 1 then
          vim.lsp.enable(server[1])
        end
      end
    end,
  },
  {
    "mason-org/mason.nvim",
    cond = not vim.g.untrusted,
    cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonLog" },
    opts = { PATH = "skip" }, -- PATH is handled in options.lua
  },
}
