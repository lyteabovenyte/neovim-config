return {
  {
    "stevearc/overseer.nvim",
    cond = not vim.g.untrusted,
    cmd = { "OverseerRun", "OverseerToggle", "OverseerShell", "OverseerTaskAction" },
    keys = {
      { "<leader>rr", "<cmd>OverseerRun<cr>", desc = "Run task" },
      { "<leader>rt", "<cmd>OverseerToggle<cr>", desc = "Task list" },
      { "<leader>rs", "<cmd>OverseerShell<cr>", desc = "Run shell command as task" },
      { "<leader>ra", "<cmd>OverseerTaskAction<cr>", desc = "Task action" },
    },
    config = function()
      local overseer = require("overseer")
      overseer.setup()
      -- Compiler output goes to quickfix, which opens when something parses.
      overseer.add_template_hook({}, function(task, hook)
        hook.add_component(task, { "on_output_quickfix", open_on_match = true })
      end)
    end,
  },
}
