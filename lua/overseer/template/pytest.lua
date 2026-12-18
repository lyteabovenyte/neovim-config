return {
  name = "pytest: current file",
  condition = { filetype = { "python" } },
  builder = function()
    return { cmd = { require("amir.util").project_python(), "-m", "pytest", "-q", vim.fn.expand("%:p") } }
  end,
}
