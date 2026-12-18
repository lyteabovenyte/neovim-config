local jobs = math.max(2, math.floor(vim.uv.available_parallelism() / 2))
return {
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=never", -- do not add includes to code under review
    "--completion-style=detailed",
    "-j=" .. jobs,
  },
  -- The defaults list c.doxygen / cpp.doxygen, which are not real filetypes.
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
}
