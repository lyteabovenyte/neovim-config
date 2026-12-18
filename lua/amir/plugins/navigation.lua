local function fzf(picker, opts)
  return function()
    require("fzf-lua")[picker](opts)
  end
end

return {
  {
    "ibhagwan/fzf-lua",
    cmd = "FzfLua",
    -- Use the picker for every "choose one" prompt (debug configs, code actions).
    init = function()
      local picker
      vim.ui.select = function(items, opts, on_choice)
        local wrapper = vim.ui.select
        require("lazy").load({ plugins = { "fzf-lua" } })
        if not picker then
          require("fzf-lua").register_ui_select()
          picker = vim.ui.select
          vim.ui.select = wrapper
        end
        -- Answer after the picker window has closed. Otherwise its Enter key also
        -- accepts the next input() prompt, such as the debugger's program path.
        picker(items, opts, function(...)
          local choice, index = ...
          vim.defer_fn(function()
            on_choice(choice, index)
          end, 100)
        end)
      end
    end,
    keys = {
      { "<leader><leader>", fzf("files"), desc = "Files" },
      { "<leader>/", fzf("live_grep"), desc = "Grep project" },
      { "<leader>ft", fzf("grep", { search = "TODO|FIXME|XXX|HACK", no_esc = true }), desc = "TODO / FIXME markers" },
      { "<leader>ff", fzf("files"), desc = "Files" },
      { "<leader>fg", fzf("live_grep"), desc = "Grep project" },
      { "<leader>fG", fzf("live_grep", { hidden = true, no_ignore = true }), desc = "Grep everything" },
      { "<leader>fw", fzf("grep_cword"), desc = "Grep word" },
      { "<leader>fv", fzf("grep_visual"), mode = "x", desc = "Grep selection" },
      { "<leader>f/", fzf("blines"), desc = "Lines in buffer" },
      { "<leader>fb", fzf("buffers"), desc = "Buffers" },
      { "<leader>fo", fzf("oldfiles"), desc = "Recent files" },
      { "<leader>f.", fzf("resume"), desc = "Resume last picker" },
      { "<leader>fs", fzf("lsp_document_symbols"), desc = "Document symbols" },
      { "<leader>fS", fzf("lsp_live_workspace_symbols"), desc = "Workspace symbols" },
      { "<leader>fr", fzf("lsp_references"), desc = "References" },
      { "<leader>fd", fzf("diagnostics_document"), desc = "Buffer diagnostics" },
      { "<leader>fD", fzf("diagnostics_workspace"), desc = "Workspace diagnostics" },
      { "<leader>fm", fzf("marks"), desc = "Marks" },
      { "<leader>fh", fzf("helptags"), desc = "Help" },
      { "<leader>fk", fzf("keymaps"), desc = "Keymaps" },
      { "<leader>fc", fzf("commands"), desc = "Command palette" },
    },
    opts = {
      defaults = { file_icons = require("amir.user").icons, git_icons = false },
      winopts = { height = 0.85, width = 0.9, preview = { layout = "flex", horizontal = "right:55%" } },
    },
  },
  {
    "stevearc/oil.nvim",
    lazy = false, -- so `nvim some/dir` opens in oil
    keys = { { "-", "<cmd>Oil<cr>", desc = "Parent directory" } },
    opts = {
      columns = { "permissions", "size" },
      view_options = { show_hidden = true },
    },
  },
}
