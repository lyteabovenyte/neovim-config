return {
  {
    "saghen/blink.cmp",
    version = "1.*", -- stable line; v2 is still making breaking changes
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      -- <C-y> accept, <C-n>/<C-p> select, <C-space> docs, <C-k> signature
      keymap = { preset = "default" },
      completion = { documentation = { auto_show = true, auto_show_delay_ms = 300 } },
      signature = { enabled = true },
      sources = { default = { "lsp", "path", "snippets", "buffer" } },
      fuzzy = { implementation = "prefer_rust_with_warning" },
    },
  },
}
