local group = vim.api.nvim_create_augroup("amir", { clear = true })
local function on(event, opts)
  opts.group = group
  vim.api.nvim_create_autocmd(event, opts)
end

on("TextYankPost", {
  callback = function()
    -- 0.13 renamed on_yank to hl_op.
    local highlight = vim.hl.hl_op or vim.hl.on_yank
    highlight()
  end,
})

on("BufReadPost", {
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) and vim.bo[ev.buf].filetype ~= "gitcommit" then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Executables opened by accident must not be rewritten as text.
on("BufReadPost", {
  callback = function(ev)
    local f = io.open(ev.match, "rb")
    if not f then
      return
    end
    local head = f:read(1024) or ""
    f:close()
    local magic = head:sub(1, 4)
    local known = magic == "\127ELF" or magic == "\207\250\237\254" or magic == "\202\254\186\190" or head:sub(1, 2) == "MZ"
    if known and head:find("\0", 1, true) then
      vim.bo[ev.buf].readonly = true
      vim.bo[ev.buf].modifiable = false
      vim.bo[ev.buf].swapfile = false
      vim.schedule(function()
        vim.notify("Executable file: read-only. Use :Hex, :BinInfo or :Disasm")
      end)
    end
  end,
})

on("BufWritePre", {
  callback = function(ev)
    if not ev.match:match("^%w+://") then
      vim.fn.mkdir(vim.fn.fnamemodify(ev.match, ":p:h"), "p")
    end
  end,
})

on("FileType", {
  pattern = { "help", "qf", "checkhealth" },
  callback = function(ev)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true, desc = "Close" })
  end,
})

-- Keep splits balanced when the terminal window changes size.
on("VimResized", {
  callback = function()
    local tab = vim.api.nvim_get_current_tabpage()
    vim.cmd("tabdo wincmd =")
    vim.api.nvim_set_current_tabpage(tab)
  end,
})

-- :q on the last editor window also closes the sidebars.
on("QuitPre", {
  callback = function()
    local editors = 0
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      local ft = vim.bo[buf].filetype
      if vim.api.nvim_win_get_config(win).relative == "" and ft ~= "NvimTree" and ft ~= "aerial" and vim.bo[buf].buftype ~= "terminal" then
        editors = editors + 1
      end
    end
    if editors <= 1 and vim.bo.buftype == "" then
      require("amir.tools.layout").close_sidebars()
      require("amir.tools.terminal").close()
    end
  end,
})

-- A cleaner look: the cursor line only in the window you are working in.
on({ "WinEnter", "VimEnter" }, {
  callback = function()
    if vim.bo.buftype == "" then
      vim.wo.cursorline = not vim.g.amir_clean
    end
  end,
})
on("WinLeave", {
  callback = function()
    vim.wo.cursorline = false
  end,
})

require("amir.tools.look").setup()
require("amir.tools.hex").setup()
require("amir.tools.binary").setup()
