return {
  name = "cc: current file with ASan + UBSan",
  condition = { filetype = { "c", "cpp" } },
  builder = function()
    local source = vim.fn.expand("%:p")
    local compiler = vim.bo.filetype == "cpp" and "c++" or "cc"
    return {
      cmd = {
        compiler,
        "-g3",
        "-O1",
        "-Wall",
        "-Wextra",
        "-fno-omit-frame-pointer",
        "-fsanitize=address,undefined",
        source,
        "-o",
        vim.fn.expand("%:p:r") .. ".san",
      },
    }
  end,
}
