local parsers = {
  "asm",
  "nasm",
  "bash",
  "c",
  "cpp",
  "cmake",
  "make",
  "rust",
  "python",
  "lua",
  "luadoc",
  "vim",
  "vimdoc",
  "query",
  "markdown",
  "markdown_inline",
  "json",
  "yaml",
  "toml",
  "diff",
  "git_rebase",
  "linkerscript",
  "dockerfile",
}

local function highlight(buf)
  if vim.bo[buf].buftype ~= "" then
    return
  end
  local name = vim.api.nvim_buf_get_name(buf)
  local stat = name ~= "" and vim.uv.fs_stat(name)
  if stat and stat.size > 1.5 * 1024 * 1024 then
    return -- keep huge files responsive
  end
  if pcall(vim.treesitter.start, buf) then
    vim.wo[0][0].foldmethod = "expr"
    vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
  end
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- the plugin does not support lazy loading
    build = function()
      if vim.fn.executable("tree-sitter") == 1 then
        require("nvim-treesitter").update():wait(600000)
      end
    end,
    config = function()
      vim.api.nvim_create_user_command("TSInstallCore", function()
        if vim.fn.executable("tree-sitter") == 0 then
          return vim.notify("Install tree-sitter-cli 0.26.1+ first", vim.log.levels.ERROR)
        end
        require("nvim-treesitter").install(parsers, { summary = true }):wait(900000)
      end, { desc = "Install the parsers this config uses" })
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("amir_treesitter", { clear = true }),
        callback = function(ev)
          highlight(ev.buf)
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      require("nvim-treesitter-textobjects").setup({ select = { lookahead = true } })
      local select = require("nvim-treesitter-textobjects.select")
      local move = require("nvim-treesitter-textobjects.move")
      local swap = require("nvim-treesitter-textobjects.swap")
      for lhs, query in pairs({
        af = "@function.outer",
        ["if"] = "@function.inner",
        ac = "@class.outer",
        ic = "@class.inner",
        aa = "@parameter.outer",
        ia = "@parameter.inner",
      }) do
        vim.keymap.set({ "x", "o" }, lhs, function()
          select.select_textobject(query, "textobjects")
        end, { desc = query })
      end
      for lhs, spec in pairs({
        ["]f"] = { "goto_next_start", "@function.outer" },
        ["[f"] = { "goto_previous_start", "@function.outer" },
        ["]F"] = { "goto_next_end", "@function.outer" },
        ["[F"] = { "goto_previous_end", "@function.outer" },
        ["]k"] = { "goto_next_start", "@class.outer" },
        ["[k"] = { "goto_previous_start", "@class.outer" },
      }) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move[spec[1]](spec[2], "textobjects")
        end, { desc = spec[1] .. " " .. spec[2] })
      end
      vim.keymap.set("n", "<leader>cp", function()
        swap.swap_next("@parameter.inner")
      end, { desc = "Swap parameter with next" })
      vim.keymap.set("n", "<leader>cP", function()
        swap.swap_previous("@parameter.inner")
      end, { desc = "Swap parameter with previous" })
    end,
  },
}
