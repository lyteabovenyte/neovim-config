local o = vim.o

o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
vim.opt.shortmess:append({ W = true, I = true, c = true, C = true }) -- fewer prompts and messages
o.scrolloff = 4
o.sidescrolloff = 8
o.wrap = false
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.confirm = true
o.updatetime = 250
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.foldlevel = 99
o.foldlevelstart = 99
o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

if not vim.g.untrusted then
  o.undofile = true
end

-- 'clipboard' is deliberately left empty. Use <leader>y / <leader>p for the system
-- clipboard. Over SSH with no clipboard tool, Neovim then falls back to OSC 52.

-- Cursor: block in Normal and Visual, underline in Insert.
vim.o.guicursor = "n-v-ve-c-sm:block,i-ci:hor20,r-cr-o:hor10,t:block-blinkon500-blinkoff500-TermCursor"

o.termguicolors = true
o.laststatus = 3 -- one status line for the whole window
o.showmode = false -- the status line shows the mode
o.showtabline = 2
o.winborder = "rounded"
o.pumheight = 12
o.mouse = "a"
vim.opt.fillchars = { eob = " ", fold = " ", diff = "╱" }

-- Homebrew, uv and rustup locations, so tools are found however nvim was started.
for _, dir in ipairs({ "/opt/homebrew/bin", "/opt/homebrew/opt/rustup/bin", "~/.cargo/bin", "~/.local/bin" }) do
  dir = vim.fn.expand(dir)
  if vim.uv.fs_stat(dir) and not (":" .. vim.env.PATH .. ":"):find(":" .. dir .. ":", 1, true) then
    vim.env.PATH = dir .. ":" .. vim.env.PATH
  end
end

-- Tools installed by :Mason are found without loading Mason at startup.
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if vim.uv.fs_stat(mason_bin) then
  vim.env.PATH = mason_bin .. ":" .. vim.env.PATH
end

vim.filetype.add({
  extension = { nasm = "nasm", S = "asm", ld = "ld", lds = "ld" },
  filename = { [".gdbinit"] = "gdb", [".lldbinit"] = "lldb" },
})

-- Providers for remote plugins are unused; skipping their probes saves startup time.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0
