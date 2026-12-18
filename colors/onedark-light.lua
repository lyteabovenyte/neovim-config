require("lazy").load({ plugins = { "onedark.nvim" } })
-- One Dark caches its palette, so reload it fresh like its own colors/onedark.lua does.
for name in pairs(package.loaded) do
  if name:match("onedark") then
    package.loaded[name] = nil
  end
end
vim.o.background = "light"
require("onedark").setup({ style = "light" })
require("onedark").colorscheme()
