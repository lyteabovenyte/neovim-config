-- Insert mode, C / C++ / Rust: type ;; to jump to the end of the line and finish it
-- with a semicolon. Left alone: for (;;), semicolons inside strings, comment-only
-- lines, lines that already end in ; and lines that end in { , or \
local M = {}

local function node_at(row, col)
  -- The tree is stale while typing fast, so bring it up to date first.
  local parsed, parser = pcall(vim.treesitter.get_parser, 0)
  if parsed and parser then
    pcall(parser.parse, parser, true)
  end
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = 0, pos = { row, col } })
  return ok and node or nil
end

--- The enclosing node whose type name contains `word`, if any.
local function enclosing(node, word)
  while node do
    if node:type():find(word, 1, true) then
      return node
    end
    node = node:parent()
  end
end

--- True when the cursor is inside the header of a `for (...)`.
local function in_for_header(before)
  local depth = 0
  for i = #before, 1, -1 do
    local c = before:sub(i, i)
    if c == ")" then
      depth = depth + 1
    elseif c == "(" then
      if depth == 0 then
        return before:sub(1, i - 1):match("%f[%w_]for%s*$") ~= nil
      end
      depth = depth - 1
    end
  end
  return false
end

--- Column just after the code on this line, ignoring a trailing comment.
local function code_end(line, row)
  local last = #line
  while last > 0 and line:sub(last, last):match("%s") do
    last = last - 1
  end
  if last == 0 then
    return 0
  end
  local comment = enclosing(node_at(row, last - 1), "comment")
  if comment then
    local srow, scol = comment:range()
    if srow == row then
      local code = line:sub(1, scol):gsub("%s+$", "")
      return #code
    end
  end
  return last
end

--- Decide, without changing the buffer, whether ;; should act or stay literal.
function M.act()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  local before = line:sub(1, col)
  if in_for_header(before) then
    return false
  end
  local node = node_at(row - 1, math.max(col - 1, 0))
  if enclosing(node, "string") then
    return false
  end
  local comment = enclosing(node, "comment")
  if comment then
    local srow, scol = comment:range()
    local code_before = srow == row - 1 and line:sub(1, scol):match("%S")
    if not code_before then
      return false -- comment-only line, or inside a multi-line comment
    end
  end
  return true
end

function M.finish()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  -- One-line block such as `{ return a| }`: the ; goes before the closing brace.
  local before, after = line:sub(1, col), line:sub(col + 1)
  local code = before:gsub("%s+$", "")
  local brace_next = after:match("^%s*}") ~= nil
  local initializer = enclosing(node_at(row - 1, math.max(col - 1, 0)), "initializer") ~= nil
  if brace_next and code:match("{$") then
    -- `{|}` with nothing typed yet: only move to the end of the line.
    vim.api.nvim_win_set_cursor(0, { row, #line })
    return
  end
  if brace_next and not initializer and code ~= "" and not code:match("[;,\\]$") then
    vim.api.nvim_buf_set_text(0, row - 1, #code, row - 1, col, { ";" .. (after:match("^%s") and " " or "") })
    vim.api.nvim_win_set_cursor(0, { row, #vim.api.nvim_get_current_line() })
    return
  end
  local stop = code_end(line, row - 1)
  local last = line:sub(stop, stop)
  if stop > 0 and not last:match("[;{,\\]") then
    vim.api.nvim_buf_set_text(0, row - 1, stop, row - 1, stop, { ";" })
  end
  local new = vim.api.nvim_get_current_line()
  vim.api.nvim_win_set_cursor(0, { row, #new })
end

function M.attach(buf)
  if vim.b[buf].amir_semicolon or not require("amir.user").smart_semicolon then
    return
  end
  vim.b[buf].amir_semicolon = true
  vim.keymap.set("i", ";;", function()
    return M.act() and "<Cmd>lua require('amir.tools.semicolon').finish()<CR>" or ";;"
  end, { buffer = buf, expr = true, replace_keycodes = true, desc = "End the line with ;" })
end

return M
