local trusted = not vim.g.untrusted -- repo Git config can run programs (core.fsmonitor)

return {
  {
    "lewis6991/gitsigns.nvim",
    cond = trusted,
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
        end
        for lhs, dir in pairs({ ["]c"] = "next", ["[c"] = "prev" }) do
          map("n", lhs, function()
            if vim.wo.diff then
              vim.cmd.normal({ lhs, bang = true })
            else
              gs.nav_hunk(dir)
            end
          end, dir .. " hunk")
        end
        map("n", "<leader>hs", gs.stage_hunk, "Stage / unstage hunk")
        map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
        map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
        map("n", "<leader>hb", function()
          gs.blame_line({ full = true })
        end, "Blame line")
        map("n", "<leader>hB", gs.blame, "Blame buffer")
        map("n", "<leader>hd", gs.diffthis, "Diff against index")
      end,
    },
  },
  {
    "dlyongemallo/diffview-plus.nvim", -- maintained fork of sindrets/diffview.nvim
    cond = trusted,
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>gv", "<cmd>DiffviewOpen<cr>", desc = "Review changes / resolve conflicts" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diff view" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>gh", ":DiffviewFileHistory<cr>", mode = "x", desc = "Range history" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Repository history" },
      {
        "<leader>gS",
        function()
          local pattern = vim.fn.input("History of changes matching: ", vim.fn.expand("<cword>"))
          if pattern ~= "" then
            vim.cmd({ cmd = "DiffviewFileHistory", args = { "-G" .. pattern:gsub(" ", "\\ ") } })
          end
        end,
        desc = "Pickaxe: when did this change",
      },
      { "<leader>gl", "<cmd>FzfLua git_commits<cr>", desc = "Commits" },
      { "<leader>gs", "<cmd>FzfLua git_status<cr>", desc = "Status" },
    },
    opts = { use_icons = false },
  },
}
