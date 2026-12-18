-- Untrusted mode, for reading code you do not trust:
--     NVIM_UNTRUSTED=1 nvim
-- Turns off everything that can execute project-controlled code: language servers
-- (build.rs, proc macros), formatters, task runners, debuggers, Git integrations,
-- local config files. It is NOT a sandbox. Hostile samples still belong in a VM.
local untrusted = vim.env.NVIM_UNTRUSTED == "1"
vim.g.untrusted = untrusted

-- Always off: modelines and local rc files let file contents change editor state.
vim.o.modeline = false
vim.o.exrc = false

if untrusted then
  vim.g.editorconfig = false
  vim.o.swapfile = false
  vim.o.undofile = false
  vim.o.shada = "" -- keep nothing from this session
  -- Do not let the built-in archive readers parse hostile archives.
  vim.g.loaded_tarPlugin = 1
  vim.g.loaded_zipPlugin = 1
  vim.api.nvim_create_autocmd("VimEnter", {
    callback = function()
      vim.notify("UNTRUSTED mode: LSP, format, tasks, DAP and Git plugins are disabled", vim.log.levels.WARN)
    end,
  })
end
