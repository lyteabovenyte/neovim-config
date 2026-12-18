local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  if vim.g.untrusted then
    return -- never fetch code during an untrusted session
  end
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({ { "Could not clone lazy.nvim:\n" .. out, "ErrorMsg" } }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "amir.plugins" } },
  -- Default is true: lazy.nvim would pick up a .lazy.lua from the working directory.
  local_spec = false,
  rocks = { enabled = false },
  checker = { enabled = false }, -- update on purpose, not in the background
  change_detection = { enabled = false },
  install = { missing = not vim.g.untrusted },
  performance = {
    rtp = { disabled_plugins = { "netrwPlugin", "tutor", "tohtml" } },
  },
  ui = {
    icons = {
      cmd = "cmd",
      config = "cfg",
      event = "ev",
      ft = "ft",
      init = "init",
      keys = "key",
      plugin = "plg",
      runtime = "rt",
      require = "req",
      source = "src",
      start = "start",
      task = "task",
      lazy = "lazy",
    },
  },
})
