local function root(opts)
  return vim.fs.root(opts.dir, "CMakeLists.txt")
end

return {
  cache_key = root,
  generator = function(opts, cb)
    local dir = root(opts)
    if not dir or vim.fn.executable("cmake") == 0 then
      return cb({})
    end
    local function task(name, cmd)
      return {
        name = name,
        builder = function()
          return { cmd = cmd, cwd = dir }
        end,
      }
    end
    cb({
      task("cmake configure (debug + compile_commands)", {
        "cmake",
        "-S",
        ".",
        "-B",
        "build",
        "-DCMAKE_BUILD_TYPE=Debug",
        "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
      }),
      task("cmake build", { "cmake", "--build", "build", "--parallel" }),
      task("ctest", { "ctest", "--test-dir", "build", "--output-on-failure" }),
    })
  end,
}
