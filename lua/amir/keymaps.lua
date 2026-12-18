-- Editor-level mappings. Plugin mappings live next to their plugin spec.
-- Neovim defaults are kept: K, grn, gra, grr, gri, grt, gO, gc, [d ]d, [q ]q,
-- an/in (syntax selection) and Q (multiple cursors).
local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

-- Everyday editing -----------------------------------------------------------
-- Esc clears search highlight and, on 0.13, extra cursors (<C-l> moves windows here).
map("n", "<Esc>", function()
  vim.cmd("nohlsearch")
  vim.cmd("diffupdate")
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("nvim.multicursor"), 0, -1)
end, "Clear highlights and cursors")
map({ "n", "i", "x" }, "<C-s>", "<cmd>update<cr><Esc>", "Save")
map("x", "<", "<gv", "Indent left")
map("x", ">", ">gv", "Indent right")
map("n", "<A-j>", "<cmd>move .+1<cr>==", "Move line down")
map("n", "<A-k>", "<cmd>move .-2<cr>==", "Move line up")
map("x", "<A-j>", ":move '>+1<cr>gv=gv", "Move selection down")
map("x", "<A-k>", ":move '<-2<cr>gv=gv", "Move selection up")
map("n", "<C-d>", "<C-d>zz", "Half page down")
map("n", "<C-u>", "<C-u>zz", "Half page up")
map("n", "n", "nzzzv", "Next match")
map("n", "N", "Nzzzv", "Previous match")

map({ "n", "x" }, "<leader>y", '"+y', "Yank to system clipboard")
map({ "n", "x" }, "<leader>p", '"+p', "Paste from system clipboard")
map("x", "<leader>P", '"_dP', "Paste over, keep register")

-- Windows ----------------------------------------------------------------------
map("n", "<leader>wv", "<C-w>v", "Split right")
map("n", "<leader>ws", "<C-w>s", "Split below")
map("n", "<leader>wq", "<C-w>q", "Close window")
map("n", "<leader>wo", "<C-w>o", "Only this window")
map("n", "<leader>w=", "<C-w>=", "Equal sizes")
for key, side in pairs({ H = "far left", J = "bottom", K = "top", L = "far right" }) do
  map("n", "<leader>w" .. key, "<C-w>" .. key, "Move window to " .. side)
end
map("n", "<leader>ww", function()
  local win = Snacks.picker.util.pick_win()
  if win then
    vim.api.nvim_set_current_win(win)
  end
end, "Pick a window")
map("n", "<leader>wt", "<C-w>T", "Move window to its own workspace")

-- Workspaces (Vim tab pages) ---------------------------------------------------
map("n", "<leader><Tab>n", "<cmd>tabnew<cr>", "New workspace")
map("n", "<leader><Tab><Tab>", "<cmd>tabnext<cr>", "Next workspace")
map("n", "<leader><Tab>p", "<cmd>tabprevious<cr>", "Previous workspace")
map("n", "<leader><Tab>q", "<cmd>tabclose<cr>", "Close workspace")
map("n", "<leader><Tab>o", "<cmd>tabonly<cr>", "Only this workspace")

map("n", "<leader>ut", function()
  require("amir.themes").pick()
end, "Choose theme")
map("n", "<leader>uL", function()
  require("amir.themes").pick("light")
end, "Choose a light theme")
map("n", "<leader>ub", function()
  require("amir.themes").flip()
end, "Flip light / dark")
map("n", "<leader>uC", function()
  require("amir.tools.look").clean()
end, "Clean mode")
map("n", "<leader>uT", function()
  require("amir.tools.look").transparent()
end, "Transparent background")
map("n", "<leader>?", function()
  require("amir.tools.look").keys()
end, "All keys")

map("n", "<leader>wz", function()
  MiniMisc.zoom()
end, "Zoom window")
map("n", "<leader>wi", function()
  require("amir.tools.layout").ide()
end, "Toggle IDE layout")

-- Pins -------------------------------------------------------------------------
-- Four pins for the places you keep returning to (global marks A-D).
for i, mark in ipairs({ "A", "B", "C", "D" }) do
  map("n", "<leader>m" .. i, "m" .. mark, "Pin " .. i .. " here")
  map("n", "<leader>" .. i, function()
    if not pcall(vim.cmd.normal, { "`" .. mark, bang = true }) then
      vim.notify("Pin " .. i .. " is not set")
    end
  end, "Jump to pin " .. i)
end

map("n", "<leader>qq", "<cmd>confirm qall<cr>", "Quit Neovim")

-- Diagnostics ------------------------------------------------------------------
map("n", "<leader>xq", function()
  local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
  vim.cmd(open and "cclose" or "copen")
end, "Toggle quickfix")

-- Toggles ----------------------------------------------------------------------
map("n", "<leader>uw", "<cmd>set wrap!<cr>", "Toggle wrap")
map("n", "<leader>us", "<cmd>set spell!<cr>", "Toggle spell")
map("n", "<leader>ud", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, "Toggle diagnostics")
map("n", "<leader>ul", function()
  local on = not vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({ virtual_lines = on and { current_line = true } or false })
end, "Toggle diagnostic virtual lines")
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, "Toggle inlay hints")

-- Pro toggles ------------------------------------------------------------------
map("n", "<leader>uu", function()
  vim.cmd.packadd("nvim.undotree")
  vim.cmd.Undotree()
end, "Undo tree")
map("n", "<leader>uz", function()
  Snacks.zen()
end, "Zen mode")
map("n", "<leader>un", function()
  Snacks.notifier.show_history()
end, "Notification history")

-- Terminal ---------------------------------------------------------------------
local terminal = require("amir.tools.terminal")
map("t", "<Esc><Esc>", [[<C-\><C-n>]], "Leave terminal mode")
map("n", "<leader>tt", function()
  terminal.toggle()
end, "Bottom terminal")
for _, key in ipairs({ "<C-/>", "<C-_>" }) do
  map({ "n", "t" }, key, function()
    terminal.toggle()
  end, "Bottom terminal")
end
map("n", "<leader>tf", function()
  terminal.float({ vim.o.shell })
end, "Floating terminal")
map("n", "<leader>gg", function()
  if vim.g.untrusted then
    return vim.notify("Git tools are off in untrusted mode", vim.log.levels.WARN)
  end
  if vim.fn.executable("lazygit") == 0 then
    return vim.notify("lazygit is not installed", vim.log.levels.WARN)
  end
  Snacks.lazygit()
end, "Lazygit")

vim.api.nvim_create_user_command("GdbTerm", function(o)
  terminal.run({ "gdb", "-q", "--args", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "GDB in a terminal split" })
vim.api.nvim_create_user_command("Lldb", function(o)
  terminal.run({ "lldb", "--", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "LLDB in a terminal split" })
vim.api.nvim_create_user_command("R2", function(o)
  terminal.run({ "r2", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "radare2 in a terminal split" })

-- Binary inspection, notes, sessions -------------------------------------------
local binary = require("amir.tools.binary")
map("n", "<leader>ih", "<cmd>Hex<cr>", "Hex view (read-only)")
map("n", "<leader>iH", "<cmd>Hex!<cr>", "Hex view (writable)")
map("n", "<leader>ii", binary.info, "Binary headers")
map("n", "<leader>id", binary.disasm, "Disassemble")
map("n", "<leader>is", binary.symbols, "Symbols (nm)")
map("n", "<leader>iS", binary.strings, "Strings with offsets")

local notes = require("amir.tools.notes")
map("n", "<leader>nn", notes.open, "Project notes")
map({ "n", "x" }, "<leader>na", notes.add, "Add location to notes")
map("n", "<leader>ns", notes.scratch, "Scratch buffer")

local session = require("amir.tools.session")
map("n", "<leader>qs", session.save, "Save session for this directory")
map("n", "<leader>ql", session.load, "Load session for this directory")
