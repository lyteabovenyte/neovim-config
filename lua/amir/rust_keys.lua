-- Every Rust action lives under <leader>R, in .rs files and in Cargo.toml.
local M = {}

local function mapper(buf)
  return function(lhs, rhs, desc, mode)
    vim.keymap.set(mode or "n", "<leader>R" .. lhs, rhs, { buffer = buf, desc = desc })
  end
end

--- Run a cargo (or other) command in this file's package.
local function run(...)
  local cmd = { ... }
  return function()
    require("amir.tools.terminal").run(cmd, vim.fs.root(0, "Cargo.toml"))
  end
end

local function shared(map)
  map("b", run("cargo", "build"), "Build")
  map("B", run("cargo", "build", "--release"), "Build release")
  map("c", run("cargo", "check", "--all-targets"), "Check")
  map("k", run("cargo", "clippy", "--all-targets"), "Clippy")
  map("n", run("cargo", "nextest", "run"), "Test with nextest")
  map("w", run("bacon"), "Watch with bacon")
  map("F", run("cargo", "fmt"), "Format whole package")
  map("A", run("cargo", "audit"), "Audit: known vulnerabilities")
  map("N", run("cargo", "deny", "check"), "Deny: licences and sources")
  map("G", run("cargo", "geiger"), "Geiger: unsafe usage")
  map("M", run("cargo", "+nightly", "miri", "test"), "Miri: undefined behaviour")
  map("L", run("cargo", "llvm-cov"), "Coverage")
  map("O", run("cargo", "outdated"), "Outdated dependencies")
end

function M.source(buf)
  if vim.g.untrusted then
    return
  end
  local map = mapper(buf)
  local function lsp(...)
    local args = { ... }
    return function()
      vim.cmd.RustLsp(#args == 1 and args[1] or args)
    end
  end
  shared(map)
  map("x", run("cargo", "expand"), "Expand the whole crate")
  map("r", lsp("runnables"), "Runnables")
  map("l", lsp({ "runnables", bang = true }), "Run last again")
  map("t", lsp("testables"), "Testables")
  map("T", lsp("relatedTests"), "Tests for this item")
  map("d", lsp("debuggables"), "Debuggables")
  map("a", lsp("codeAction"), "Code actions (grouped)")
  map("h", lsp("hover", "actions"), "Hover actions")
  map("m", lsp("expandMacro"), "Expand macro here")
  map("e", lsp("explainError"), "Explain error")
  map("D", lsp("renderDiagnostic"), "Full compiler diagnostic")
  map("o", lsp("openDocs"), "Open docs.rs")
  map("C", lsp("openCargo"), "Open Cargo.toml")
  map("p", lsp("parentModule"), "Parent module")
  map("j", lsp("joinLines"), "Join lines")
  map("u", lsp("moveItem", "up"), "Move item up")
  map("i", lsp("moveItem", "down"), "Move item down")
  map("s", lsp("ssr"), "Structural search and replace")
  map("H", lsp("view", "hir"), "View HIR")
  map("I", lsp("view", "mir"), "View MIR")
  map("y", lsp("syntaxTree"), "Syntax tree")
  map("R", lsp("reloadWorkspace"), "Reload workspace")
  vim.keymap.set("n", "K", lsp("hover", "actions"), { buffer = buf, desc = "Hover with actions" })
end

function M.cargo_toml(buf)
  if vim.g.untrusted then
    return
  end
  local map = mapper(buf)
  local function crates(fn)
    return function()
      require("crates")[fn]()
    end
  end
  shared(map)
  map("v", crates("show_versions_popup"), "Crate versions")
  map("f", crates("show_features_popup"), "Crate features")
  map("d", crates("show_dependencies_popup"), "Crate dependencies")
  map("u", crates("update_crate"), "Update crate")
  map("U", crates("upgrade_crate"), "Upgrade crate (major)")
  map("a", crates("upgrade_all_crates"), "Upgrade all crates")
  map("h", crates("open_homepage"), "Homepage")
  map("r", crates("open_repository"), "Repository")
  map("o", crates("open_documentation"), "Documentation")
end

return M
