# Research and design report (checked 2026-12-14)

## Summary
A small stack on top of Neovim's built-in LSP, treesitter, diagnostics, comments,
Termdebug and quickfix. 52 plugin repositories including the manager, one
completion engine, one linter layer. Now tuned for an Apple Silicon Mac.

## Your existing layout (judged from names only; file contents were not provided)
- `nvim/lazy/`: lazy.nvim installs plugins in `stdpath("data")/lazy`
  (`~/.local/share/nvim/lazy`), not in the config folder. A `lazy/` directory in
  the config is probably a manual clone or a custom root. Check before deleting;
  the installer backs up the whole folder.
- `c_c++.lua`: `+` in a module name is awkward; C/C++ is now `after/lsp/clangd.lua`
  plus the shared LSP, DAP and task specs.
- `lsp/cmp/rust/treesitter/plugins.lua` in one flat folder: split into core,
  `plugins/`, and `tools/`.

## Decisions
Activity = last commit seen in a clone on the check date.

| Choice (activity) | Purpose | Considered | Why / cost |
|---|---|---|---|
| lazy.nvim (2025-12) | plugins | built-in `vim.pack` | requested, mature lazy loading; quiet for a year, so `vim.pack` is the fallback |
| blink.cmp 1.x (2026-12) | completion, signatures, snippets | built-in completion, nvim-cmp | one plugin covers all; v2 is breaking; downloads a prebuilt matcher |
| friendly-snippets (2026-11) | snippets | LuaSnip | data only |
| nvim-lspconfig (2026-12) | server definitions | hand-written | overridden in `after/lsp/` |
| rustaceanvim 9 (2026-12) | Rust | plain rust_analyzer | runnables, tests, DAP, macro expansion; needs 0.12+ |
| nvim-treesitter `main` (2026-12) | parsers, queries | manual parsers | archived April 2026, later resumed; needs CLI; watch this one |
| textobjects `main` (2026-09) | structural motions | mini.ai | parameter swap |
| fzf-lua (2026-12) | pickers | telescope, snacks | fast on large trees; needs fzf |
| oil.nvim (2026-12) | files | 0.13 `dir` (read-only), neo-tree | shows permissions; edit filesystem as text |
| gitsigns (2026-12) | hunks, blame | mini.diff | standard |
| diffview-plus (2026-12) | review, history, conflicts | diffview (last 2024-06), codediff, neogit | maintained fork; smaller community, higher risk |
| conform (2026-12) | formatting | LSP only | per-project rules |
| nvim-dap (2026-12) | debugging | Termdebug only | DAP UI; Termdebug kept for raw GDB |
| nvim-dap-view (2026-12) | debug panes | nvim-dap-ui (last 2026-07) | lighter |
| overseer (2026-12) | async tasks | `:make` | non-blocking, make/cargo built in; CMake template added |
| mini.nvim (2026-12) | surround, key clues | which-key (last 2025-10), nvim-surround | two needs, one repo |
| vscode.nvim (2026-12) | default theme (dark and light) | tokyonight, catppuccin | requested; active |
| tokyonight (2026-12) | theme | catppuccin, kanagawa (quiet since 05) | active, styles most plugins |
| nvim-tree (2026-12) | explorer sidebar | neo-tree, mini.files | single repo; oil stays for editing directories |
| aerial (2026-12) | outline sidebar | `gO`, outline.nvim | persistent symbol pane |
| flash (2026-08) | jump motions | mini.jump2d | treesitter selection too; quieter upstream |
| mini.nvim extras | icons, pairs, TODO highlight | | no extra repositories |
| snacks (2026-12) | start page, indent scope, smooth scroll, notifications, zen, lazygit | alpha, noice | replaces several plugins |
| lualine (2026-05) | status line | mini.statusline | richer; no commits since June |
| dropbar, treesitter-context (2026-11) | breadcrumbs, sticky signature | nvim-navic | orientation in large files |
| smear-cursor, rainbow-delimiters (2026) | cursor glide while typing, bracket colours | neoscroll | smear is enabled only in Insert mode (no trail on Page Up/Down). It cannot draw an underline: while moving the cursor is a thin bar, at rest it is your underline |
| tiny-inline-diagnostic, render-markdown (2026-12) | readability | virtual_text | |
| trouble, grug-far, quicker (2026) | lists, search and replace | quickfix only | |
| neotest (2026-08) | per-test run and debug | overseer only | uses rustaceanvim's adapter; needs no plenary |
| crates.nvim (2026-09), taplo | Cargo.toml | none | |
| barbar (2026-06) | file tabs | bufferline (last 2025-01), mini.tabline | pin, reorder, jump; quiet since June |
| smart-splits (2026-12) | move, resize, swap windows | built-in `<C-w>` | very active, tmux aware |
| scope.nvim (2026-11) | files per tab page | none | |
| solarized.nvim (2026-04), vim-solarized8 (2026-03) | Solarized and Selenized, light and dark | solarized-osaka (dark only), neosolarized and NeoSolarized (2025), nvim-solarized-lua (2024) | solarized.nvim has both palettes; solarized8 is the colour-accurate classic |
| zenbones (2026-06), onedarkpro (2026-09), gruvbox-material (2026-12) | more light themes | bluloco (needs lush), newpaper, material (last 2026-02), github-nvim-theme (2024-12) | zenbones runs in compat mode, no lush; auto-dark-mode (2026-09) is optional |
| catppuccin, kanagawa, rose-pine, gruvbox, nightfox, onedark, everforest | themes | | load only when chosen; kanagawa and rose-pine quiet since May |
| mason.nvim (2026-06) | optional installer | system packages only | only on `:Mason` |

Tools: clangd; ty (1.0 on 2026-12-01) with basedpyright fallback; ruff; bashls +
shellcheck; lua_ls; asm-lsp.

Rejected on maintenance grounds (no commits in six months on 2026-12-14):
noice (since 2025-11), bufferline (2025-01), edgy (2025-10), todo-comments
(2025-11). Also not added: nvim-lint, hex.nvim, toggleterm, harpoon (four global
marks do the job), telescope (fzf-lua covers it).

## Engineering judgments backed by tests here
- Debugger launch, same program and breakpoint, 10 runs each on Ubuntu 24.04:
  LLDB 18 stopped 10/10, GDB 15.1 DAP 3/10. So GDB DAP is opt-in
  (`vim.g.gdb_dap = true`); Termdebug worked and is the GDB route. Newer GDB
  releases were not tested.
- `gitcommit` parser ran out of memory on a 4 GB machine; dropped.
- rustaceanvim looks for `lldb-dap`, not Ubuntu's `lldb-dap-18`; adapter supplied.
- lazy.nvim's `local_spec` defaults to true (project `.lazy.lua`); disabled.
- ty before 0.0.84 had a code execution flaw on crafted projects (see changelog);
  keep it updated and use untrusted mode for hostile code.

## Performance
Headless start with a C file: about 137 ms on the x86-64 test machine (about 90 ms
for the first version). Not measured on an M1.

## Behaviour notes
- `;;` (tools/semicolon.lua) forces a syntax-tree refresh first, because the tree is
  stale while typing fast, then skips strings, comment-only lines, `for (...)`
  headers, brace initialisers and lines ending in `;`, `{`, `,` or `\`.
- smear-cursor has no underline option for Insert mode (it draws a vertical bar).
  amir loads a copy of its shape rule in which Insert counts like Replace, which draws
  a bar along the cell bottom. If an update changes that code, the glide is switched
  off instead of showing a bar. The glide is enabled only in Insert mode.

## Sources
- https://neovim.io/news/release-0.13/ and `:help news` in the 0.13.0 build
- https://github.com/nvim-treesitter/nvim-treesitter
- https://github.com/saghen/blink.cmp
- https://github.com/folke/lazy.nvim
- https://github.com/mrcjkb/rustaceanvim
- https://github.com/dlyongemallo/diffview-plus.nvim
- https://github.com/igorlfs/nvim-dap-view
- https://astral.sh/blog/ty-1.0
- https://raw.githubusercontent.com/astral-sh/ty/1.0.0/CHANGELOG.md
- https://sourceware.org/gdb/current/onlinedocs/gdb.html/Debug-Adapter-Protocol.html
- https://formulae.brew.sh/formula/tree-sitter-cli
- https://github.com/folke/snacks.nvim
- https://github.com/Homebrew/homebrew-core (formula checks)
- Other plugins: their GitHub repositories, at the commits in `lazy-lock.json`.

## Validation
Tested on Ubuntu 24.04 x86-64 (no Mac available): installer from a clean HOME,
parsers, LSP for C, Python, shell and Rust, LLDB session run from the keys in a
real terminal, screen renders of start page, IDE layout, key menu and debug panes,
cursor shape escape codes, new mappings, `:q` with sidebars, untrusted mode,
Neovim 0.13.0 and 0.12.7. The macOS branch of the installer was run only against
stand-in commands.

Also tested with Rust 1.100.1: neotest, CodeLLDB breakpoint, crate version hints,
taplo, macro expansion, MIR view, Trouble, grug-far, undo tree, zen mode.
Themes: all 33 names load, backgrounds checked (Solarized light #fdf6e3, dark
#002b36); typing-only cursor smoothing checked in a real terminal. Nested
`:colorscheme` calls are ignored by Neovim, so wrapper schemes in `colors/` run the
underlying scheme file instead.

Not tested: anything on real macOS (Homebrew packages, font, Option keys, Mach-O
inspection), how the animations feel, Mason's download of CodeLLDB, lazygit,
interactive completion, asm-lsp, lua_ls, attach and remote debugging.

## Next, by value
1. Run on the Mac and fix what `:checkhealth amir` reports.
2. Port anything you want to keep from the old `lua/amir/`.
3. Add a `compile_commands.json` habit (`bear`) for Make projects.
