local util = require("amir.util")

local function program()
  local path = vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file")
  return path ~= "" and path or require("dap").ABORT
end

local function args()
  -- Split on whitespace. For arguments containing spaces, use .vscode/launch.json.
  return vim.split(vim.fn.input("Arguments: "), "%s+", { trimempty = true })
end

local function configure()
  local dap = require("dap")
  local native = {}

  local lldb = util.lldb_dap()
  if lldb then
    dap.adapters.lldb = { type = "executable", command = lldb, name = "lldb" }
    vim.list_extend(native, {
      { name = "LLDB: launch", type = "lldb", request = "launch", program = program, args = args, cwd = "${workspaceFolder}" },
      { name = "LLDB: attach to process", type = "lldb", request = "attach", pid = require("dap.utils").pick_process },
    })
  end

  -- GDB's own DAP mode is opt-in: with GDB 15.1 (Ubuntu 24.04) it stopped at a
  -- breakpoint in only 3 of 10 test launches (LLDB: 10 of 10). Set vim.g.gdb_dap
  -- = true to try a newer GDB. Otherwise use <leader>dg for GDB.
  if vim.g.gdb_dap and vim.fn.executable("gdb") == 1 then
    dap.adapters.gdb = {
      type = "executable",
      command = "gdb",
      args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
    }
    -- With nvim-dap, GDB rejects the exception-filter request ("notStopped"), so do
    -- not send it. Use `catch throw` in the REPL to break on C++ exceptions.
    dap.listeners.after.initialize.amir_gdb = function(session)
      if session.config.type == "gdb" and session.capabilities then
        session.capabilities.exceptionBreakpointFilters = nil
      end
    end
    vim.list_extend(native, {
      { name = "GDB: launch", type = "gdb", request = "launch", program = program, args = args, cwd = "${workspaceFolder}" },
      {
        name = "GDB: stop at main",
        type = "gdb",
        request = "launch",
        program = program,
        args = args,
        cwd = "${workspaceFolder}",
        stopAtBeginningOfMainSubprogram = true,
      },
      { name = "GDB: attach to process", type = "gdb", request = "attach", pid = require("dap.utils").pick_process },
      {
        name = "GDB: remote target (gdbserver / QEMU)",
        type = "gdb",
        request = "attach",
        program = program,
        target = function()
          return vim.fn.input("Target: ", "localhost:1234")
        end,
      },
    })
  end

  for _, ft in ipairs({ "c", "cpp", "rust", "asm" }) do
    dap.configurations[ft] = vim.list_extend({}, native)
  end

  local adapter = util.first_exe({ "debugpy-adapter" })
  dap.adapters.python = adapter and { type = "executable", command = adapter }
    or { type = "executable", command = util.first_exe({ "python3", "python" }) or "python3", args = { "-m", "debugpy.adapter" } }
  dap.configurations.python = {
    {
      name = "Python: current file",
      type = "python",
      request = "launch",
      program = "${file}",
      pythonPath = util.project_python,
      console = "integratedTerminal",
    },
    {
      name = "Python: current file with arguments",
      type = "python",
      request = "launch",
      program = "${file}",
      args = args,
      pythonPath = util.project_python,
      console = "integratedTerminal",
    },
  }

  -- Give the debug panes the room that the sidebars were using.
  for _, event in ipairs({ "launch", "attach" }) do
    dap.listeners.before[event].amir_layout = function()
      require("amir.tools.layout").close_sidebars()
      require("amir.tools.terminal").close()
    end
  end

  vim.fn.sign_define("DapBreakpoint", { text = "B", texthl = "DiagnosticError" })
  vim.fn.sign_define("DapBreakpointCondition", { text = "C", texthl = "DiagnosticWarn" })
  vim.fn.sign_define("DapLogPoint", { text = "L", texthl = "DiagnosticInfo" })
  vim.fn.sign_define("DapStopped", { text = ">", texthl = "DiagnosticOk", linehl = "Visual" })
end

local function dap(fn, ...)
  local extra = { ... }
  return function()
    require("dap")[fn](unpack(extra))
  end
end

-- GDB cannot debug native arm64 macOS programs, so use the LLDB console there.
local function console_debugger()
  local path = vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file")
  if path == "" then
    return
  end
  if util.apple_silicon() or vim.fn.executable("gdb") == 0 then
    return require("amir.tools.terminal").run({ "lldb", "--", path })
  end
  vim.g.termdebug_config = { wide = 163 }
  vim.cmd.packadd("termdebug")
  vim.cmd({ cmd = "Termdebug", args = { path } })
end

return {
  {
    "mfussenegger/nvim-dap",
    cond = not vim.g.untrusted,
    dependencies = {
      {
        "igorlfs/nvim-dap-view",
        opts = {
          auto_toggle = true,
          winbar = { sections = { "scopes", "watches", "breakpoints", "threads", "repl", "console" }, default_section = "scopes" },
          windows = { size = 0.3 },
        },
      },
    },
    config = configure,
    keys = {
      { "<leader>db", dap("toggle_breakpoint"), desc = "Toggle breakpoint" },
      {
        "<leader>dB",
        function()
          require("dap").set_breakpoint(vim.fn.input("Condition: "))
        end,
        desc = "Conditional breakpoint",
      },
      {
        "<leader>dl",
        function()
          require("dap").set_breakpoint(nil, nil, vim.fn.input("Log message: "))
        end,
        desc = "Log point",
      },
      { "<leader>dc", dap("continue"), desc = "Start / continue" },
      { "<F5>", dap("continue"), desc = "Start / continue" },
      { "<leader>do", dap("step_over"), desc = "Step over" },
      { "<F10>", dap("step_over"), desc = "Step over" },
      { "<leader>di", dap("step_into"), desc = "Step into" },
      { "<F11>", dap("step_into"), desc = "Step into" },
      { "<leader>dO", dap("step_out"), desc = "Step out" },
      { "<F12>", dap("step_out"), desc = "Step out" },
      { "<leader>dI", dap("step_over", { granularity = "instruction" }), desc = "Step one instruction" },
      { "<leader>dC", dap("run_to_cursor"), desc = "Run to cursor" },
      { "<leader>dt", dap("terminate"), desc = "Terminate" },
      { "<leader>dj", dap("down"), desc = "Down the stack" },
      { "<leader>dk", dap("up"), desc = "Up the stack" },
      {
        "<leader>dh",
        function()
          require("dap.ui.widgets").hover()
        end,
        desc = "Inspect value",
      },
      { "<leader>dv", "<cmd>DapViewToggle<cr>", desc = "Toggle debug view" },
      { "<leader>dw", "<cmd>DapViewWatch<cr>", mode = { "n", "x" }, desc = "Watch expression" },
      { "<leader>dr", "<cmd>DapViewJump repl<cr>", desc = "Debugger REPL" },
      { "<leader>dg", console_debugger, desc = "Debugger console (LLDB / GDB)" },
    },
  },
}
