local trusted = not vim.g.untrusted

return {
  {
    "folke/trouble.nvim", -- one panel for diagnostics, references and lists
    cmd = "Trouble",
    opts = {},
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Problems in this file" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle<cr>", desc = "Problems in workspace" },
      { "<leader>xr", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "Definitions / references panel" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols panel" },
    },
  },
  {
    "stevearc/quicker.nvim", -- the quickfix list becomes editable
    ft = "qf",
    opts = {},
  },
  {
    "MagicDuck/grug-far.nvim", -- project-wide search and replace with preview
    cmd = "GrugFar",
    keys = {
      { "<leader>sr", "<cmd>GrugFar<cr>", desc = "Search and replace" },
      {
        "<leader>sw",
        function()
          require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
        end,
        desc = "Replace word under cursor",
      },
      {
        "<leader>sr",
        function()
          require("grug-far").with_visual_selection()
        end,
        mode = "x",
        desc = "Replace selection",
      },
    },
    opts = {},
  },
  {
    "nvim-neotest/neotest", -- run and debug single tests, results in the gutter
    cond = trusted,
    dependencies = { "nvim-neotest/nvim-nio", "nvim-neotest/neotest-python" },
    config = function()
      require("neotest").setup({
        adapters = {
          require("rustaceanvim.neotest"),
          require("neotest-python")({ python = require("amir.util").project_python }),
        },
      })
    end,
    keys = {
      {
        "<leader>Tn",
        function()
          require("neotest").run.run()
        end,
        desc = "Nearest test",
      },
      {
        "<leader>Tf",
        function()
          require("neotest").run.run(vim.fn.expand("%"))
        end,
        desc = "Tests in file",
      },
      {
        "<leader>Ta",
        function()
          require("neotest").run.run(vim.uv.cwd())
        end,
        desc = "All tests",
      },
      {
        "<leader>Td",
        function()
          require("neotest").run.run({ strategy = "dap" })
        end,
        desc = "Debug nearest test",
      },
      {
        "<leader>Tl",
        function()
          require("neotest").run.run_last()
        end,
        desc = "Run last",
      },
      {
        "<leader>Ts",
        function()
          require("neotest").summary.toggle()
        end,
        desc = "Test summary",
      },
      {
        "<leader>To",
        function()
          require("neotest").output.open({ enter = true })
        end,
        desc = "Test output",
      },
      {
        "<leader>Tx",
        function()
          require("neotest").run.stop()
        end,
        desc = "Stop",
      },
    },
  },
}
