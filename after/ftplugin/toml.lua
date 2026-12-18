if vim.fs.basename(vim.api.nvim_buf_get_name(0)) == "Cargo.toml" then
  require("amir.rust_keys").cargo_toml(0)
end
