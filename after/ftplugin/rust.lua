-- A lone ' is normal in Rust (lifetimes): do not auto-pair it.
vim.keymap.set("i", "'", "'", { buffer = true })

require("amir.tools.semicolon").attach(0)
require("amir.rust_keys").source(0)
