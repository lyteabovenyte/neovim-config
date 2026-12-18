#!/usr/bin/env bash
# Neovim setup for an Apple Silicon Mac. Installs the dependencies with Homebrew,
# moves your old Neovim folders aside (nothing is deleted) and writes this config.
#   SKIP_DEPS=1 bash install-nvim.sh   # write the config only
set -euo pipefail

if [ "$(uname -s)" = "Darwin" ] && [ "${SKIP_DEPS:-0}" != "1" ]; then
  command -v brew >/dev/null || { echo "Install Homebrew from https://brew.sh, then run this again."; exit 1; }
  if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install
    echo "Finish the Command Line Tools install, then run this again."
    exit 1
  fi
  for f in neovim git ripgrep fd fzf tree-sitter-cli cmake shellcheck shfmt stylua \
    lua-language-server bash-language-server clang-format lazygit uv; do
    brew list --formula "$f" >/dev/null 2>&1 || brew install "$f" || echo "WARNING: could not install $f"
  done
  brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1 ||
    brew install --cask font-jetbrains-mono-nerd-font || echo "WARNING: could not install the font"
  export PATH="$HOME/.local/bin:$PATH"
  for t in ty ruff debugpy; do
    uv tool install "$t" || echo "WARNING: could not install $t"
  done
# --- Rust toolchain and tools -------------------------------------------------
if [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  brew list --formula rustup >/dev/null 2>&1 || brew install rustup || echo "WARNING: could not install rustup"
fi
for f in taplo cargo-nextest bacon cargo-audit cargo-deny cargo-expand cargo-llvm-cov \
  cargo-show-asm cargo-fuzz cargo-binutils cargo-outdated cargo-geiger samply; do
  brew list --formula "$f" >/dev/null 2>&1 || brew install "$f" || echo "WARNING: could not install $f"
done
export PATH="$(brew --prefix rustup)/bin:$HOME/.cargo/bin:$PATH"
rustup show active-toolchain >/dev/null 2>&1 || rustup default stable || echo "WARNING: rustup setup failed"
rustup component add rust-analyzer clippy rustfmt rust-src llvm-tools || echo "WARNING: rust components failed"
# Nightly is only used by Miri and cargo-fuzz; your default toolchain stays as it is.
rustup toolchain install nightly --profile minimal --component miri,rust-src || echo "WARNING: nightly failed"
# Make cargo available in new shells, not just inside Neovim.
if ! grep -qs "# nvim-setup: rust" "$HOME/.zshrc"; then
  printf '\nexport PATH="%s/bin:$HOME/.cargo/bin:$PATH" # nvim-setup: rust\n' "$(brew --prefix rustup)" >>"$HOME/.zshrc"
  echo "Added the Rust PATH line to ~/.zshrc"
fi
echo "Rust tool check:"
for t in rustc cargo rustfmt cargo-clippy taplo cargo-nextest bacon cargo-audit cargo-deny \
  cargo-expand cargo-llvm-cov cargo-asm cargo-fuzz cargo-objdump cargo-outdated cargo-geiger samply; do
  if command -v "$t" >/dev/null 2>&1; then echo "  ok       $t"; else echo "  MISSING  $t"; fi
done
if rust-analyzer --version >/dev/null 2>&1; then echo "  ok       rust-analyzer"; else echo "  MISSING  rust-analyzer"; fi
if [ -d "$(rustc --print sysroot 2>/dev/null)/lib/rustlib/src/rust/library" ]; then echo "  ok       rust-src"; else echo "  MISSING  rust-src"; fi
if cargo +nightly miri --version >/dev/null 2>&1; then echo "  ok       miri (nightly)"; else echo "  MISSING  miri (nightly)"; fi
  nvim --headless -u NONE -c 'if !has("nvim-0.12") | cquit | endif' -c 'qa' || brew upgrade neovim
fi

command -v nvim >/dev/null || { echo "Neovim 0.12+ is required"; exit 1; }
command -v git >/dev/null || { echo "git is required"; exit 1; }
nvim --headless -u NONE -c 'if !has("nvim-0.12") | cquit | endif' -c 'qa' || { echo "Neovim is older than 0.12"; exit 1; }
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
stamp=$(date +%Y%m%d-%H%M%S)
for d in "$CFG" "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" "${XDG_STATE_HOME:-$HOME/.local/state}/nvim" "${XDG_CACHE_HOME:-$HOME/.cache}/nvim"; do
  if [ -e "$d" ]; then mv "$d" "$d.bak-$stamp"; echo "backed up $d -> $d.bak-$stamp"; fi
done
mkdir -p "$CFG" "$CFG/after/ftplugin" "$CFG/after/lsp" "$CFG/colors" "$CFG/docs" "$CFG/examples" "$CFG/lua/amir" "$CFG/lua/amir/plugins" "$CFG/lua/amir/tools" "$CFG/lua/overseer/template"

cat > "$CFG/.stylua.toml" <<'AMIR_EOF'
indent_type = "Spaces"
indent_width = 2
column_width = 160
AMIR_EOF

cat > "$CFG/README.md" <<'AMIR_EOF'
# Neovim for systems and security work

Targets Neovim 0.13.0 (released 2026-12-09); also tested on 0.12.7.

## 1. Install
    bash install-nvim.sh

On an Apple Silicon Mac the script installs the dependencies with Homebrew
(https://brew.sh must be installed first), moves your old Neovim config, data,
state and cache to `*.bak-<time>`, writes these files, installs plugins at the
commits in `lazy-lock.json` and builds the parsers.
`SKIP_DEPS=1 bash install-nvim.sh` writes the config only.

## 2. Terminal setup (needed once)
- Font: select **JetBrainsMono Nerd Font**. Without it icons show as boxes; or set
  `icons = false` in `lua/amir/user.lua`.
- Option as Alt, or `Option-j/k` and `Option-arrows` will not work.
  Ghostty: see `examples/ghostty.conf`. iTerm2: Profiles > Keys > Left Option = Esc+.
  Terminal.app: Profiles > Keyboard > Use Option as Meta key.

lazy.nvim bootstraps itself. Keep `lazy-lock.json` in Git. Update deliberately with
`:Lazy update`; `:Lazy restore` goes back.

## Layout
    explorer | editor                    | outline
             | terminal                  |
`Space w i` toggles it (the outline is added from 130 columns up). `Space w z` zooms
one window. Starting a debug session hides sidebars and terminal and shows the
debug panes at the bottom. Personal switches live in `lua/amir/user.lua`:
`smooth_typing` (cursor glides while you type, Insert mode only), `smooth_scroll`
(off: Page Up/Down and Ctrl-d/u jump instantly), `animations`, `icons`.
`SPC ?` opens a searchable page with every key.
The cursor is a block in Normal and Visual mode and an underline in Insert.

## 3. Verify
- `:checkhealth amir` shows which external tools were found
- `:checkhealth vim.lsp`, `:checkhealth lazy`, `:checkhealth nvim-treesitter`
- `:Lazy` shows no failed plugins
- open a C file: `gd`, `K`, `]f`, `<leader>fs` work

## 4. Workflows

**C/C++.** clangd needs `compile_commands.json` at the project root or in `build/`.
CMake: `<leader>rr` > "cmake configure". Make: use `bear -- make`, or `<leader>rr`
to run targets. Errors land in quickfix (`]q` / `[q`).

**Debugging.** `<leader>db` breakpoint, `<leader>dc` start, pick "LLDB: launch".
Compile with `-g -O0`. For registers, `x/` commands, pwndbg/GEF or QEMU
(`target remote :1234`), use `<leader>dg` (real GDB inside Neovim).
GDB cannot debug native arm64 macOS programs, so on your Mac `<leader>dg` opens the
LLDB console instead. macOS may ask for permission the first time you debug
(`sudo DevToolsSecurity -enable`).

**Rust.** Every Rust action is under `Space R` (menu appears after a short pause).

| `Space R` + | Action |
|---|---|
| `r` `l` `t` `T` `d` | runnables, run last, testables, tests for item, debuggables |
| `b` `B` `c` `k` `n` `w` | build, release build, check, clippy, nextest, bacon |
| `a` `h` `m` `e` `D` | code actions, hover actions, expand macro, explain error, full diagnostic |
| `o` `C` `p` | docs.rs, Cargo.toml, parent module |
| `j` `u` `i` `s` `F` | join lines, move item up/down, structural replace, format package |
| `x` `H` `I` `y` `R` | cargo expand, HIR, MIR, syntax tree, reload workspace |
| `A` `N` `G` `M` `L` `O` | audit, deny, geiger (unsafe), Miri, coverage, outdated |

In `Cargo.toml`, `Space R` then `v f d` shows versions, features, dependencies;
`u U a` updates, upgrades, upgrades all; `h r o` opens homepage, repository, docs.
Types are shown inline (`Space u h` toggles). Shell tools also installed:
`cargo asm`, `cargo fuzz`, `cargo objdump`, `samply`.

**Python.** `.venv` or `$VIRTUAL_ENV` is detected. pytest must be installed there.

**Binaries.** `:Hex file`, `:Hex! file` (patch, keeps `.orig`), `:Disasm file symbol`,
`:BinInfo file`, `:R2 file`, `:GdbTerm file args`. None of the inspection commands
execute the target. Ghidra stays a separate application.
asm-lsp: copy `examples/asm-lsp.toml` to `<project>/.asm-lsp.toml`.

**Auditing untrusted code.** Add to your shell rc:

    alias nvu='NVIM_UNTRUSTED=1 nvim'

It disables LSP, formatting, tasks, DAP, Git plugins, the lockfile installer,
swap/undo/shada and archive browsing. It is not a sandbox. Do not run `:Hex`-type
tools on live malware outside a VM: xxd and objdump parse hostile input too.
In normal mode, opening a Rust project runs its build scripts and proc macros.

**Format on save** happens only if the project has a formatter config
(Rust: any Cargo project). `<leader>cf` formats manually, `<leader>uf` toggles.

## 5. Keys (`SPC` = Space)
Press Space and wait to see the menu. `SPC f k` searches every mapping.

**Move**

| Keys | Action |
|---|---|
| `Ctrl-h/j/k/l` | window left, down, up, right |
| `Shift-h` `Shift-l` | previous, next buffer |
| `s` `S` | jump anywhere, select syntax node |
| `SPC m 1..4`, `SPC 1..4` | set pin, jump to pin |
| `]f [f ]k [k` | next/previous function, class |
| `]c [c` `]d [d` `]q [q` | hunk, diagnostic, quickfix |

**Edit**

| Keys | Action |
|---|---|
| `;;` (Insert, C/C++/Rust) | jump to end of line and add `;` |
| `Ctrl-s` | save |
| `Option-j/k` | move line or selection |
| `gsa gsd gsr` | add, delete, replace surround |
| `gc` | comment |
| `af if ac ic aa ia` | function, class, parameter objects |
| `an` `in` (visual) | grow, shrink selection |
| `Q` | add a cursor (0.13); `Esc` clears |
| `SPC y`, `SPC p`, `SPC P` | clipboard yank, paste, paste over |

**Layout**

| Keys | Action |
|---|---|
| `SPC w i` `SPC w z` | IDE layout, zoom |
| `SPC w v/s/q/o/=` | split right, split below, close, only, equalise |
| `Option-arrows` | resize |
| `SPC e` `SPC E` `-` | explorer, reveal file, edit directory |
| `SPC o` `SPC O` | outline, outline navigator |
| `Ctrl-/` `SPC t t` `SPC t f` | bottom terminal, floating terminal |
| `Esc Esc` | leave terminal mode |
| `SPC q q` `SPC q s` `SPC q l` | quit, save session, load session |

**Find and code**

| Keys | Action |
|---|---|
| `SPC SPC`, `SPC /` | files, grep |
| `SPC f G/w/t` | grep everything, grep word, TODO markers |
| `SPC f s/S/r/d/D` | symbols, workspace symbols, references, diagnostics |
| `SPC f b/o/./m/h/c` | buffers, recent, resume, marks, help, commands |
| `gd gD K` | definition, declaration, hover |
| `grr grn gra gri grt gO` | references, rename, action, implementation, type, outline |
| `SPC c i/o/t/T/s` | callers, callees, super/subtypes, source/header |
| `SPC c f/r/a` | format, rename, action |
| `SPC c p/P` | swap parameter |

**Look: themes, light mode, clean mode**

| Keys | Action |
|---|---|
| `SPC u t` | choose a theme (live preview, remembered) |
| `SPC u L` | choose a light theme |
| `SPC u b` | flip between the light and dark version of the current theme |
| `SPC u C` | clean mode: hide numbers, signs, tab bar, breadcrumbs, guides |
| `SPC u T` | transparent background (pairs with Ghostty opacity, see `examples/ghostty.conf`) |
| `SPC ?` | every key on one page |

The default is **VS Code Dark**. Dark: VS Code, Tokyo Night (night, storm, moon),
Catppuccin (mocha, macchiato, frappe), Kanagawa (wave, dragon), Rose Pine (main, moon),
Gruvbox, Gruvbox Material, Nightfox, Carbonfox, Nordfox, One Dark, Everforest,
Zenbones, Seoulbones, Solarized, Selenized, Solarized8.
Light: Solarized, Selenized, Solarized8, VS Code Light, One Light, One Dark Light,
Tokyo Night Day, Catppuccin Latte, Rose Pine Dawn, Kanagawa Lotus, Gruvbox,
Gruvbox Material, Everforest, Dayfox, Dawnfox, Zenbones, Seoulbones.
To follow the macOS appearance automatically, set `follow_system = true` in
`lua/amir/user.lua`.

**File tabs, windows, workspaces**

| Keys | Action |
|---|---|
| `Shift-h/l`, `Option-1..9` | previous/next file tab, tab by number |
| `Option-,` `Option-.` | move tab left, right |
| `SPC b j/x` | jump to / close a tab by letter |
| `SPC b p/o/h/l/s/d` | pin, close others, close left, close right, sort, close |
| `SPC w h/j/k/l` | swap this window's file with a neighbour |
| `SPC w H/J/K/L` | move the window to an edge |
| `SPC w w`, `SPC w t` | pick a window, send window to a new workspace |
| `SPC Tab n/Tab/p/q/o` | new, next, previous, close, only workspace |

A workspace is a Vim tab page with its own set of file tabs.

**Pro tools**

| Keys | Action |
|---|---|
| `SPC T n/f/a/d/l` | test nearest, file, all, debug nearest, last |
| `SPC T s/o/x` | test summary, output, stop |
| `SPC x x/X/r/s` | problems (file, workspace), references panel, symbols panel |
| `SPC s r`, `SPC s w` | search and replace, replace word |
| `]]` `[[` | next, previous use of the symbol |
| `[x`, `SPC ;` | jump up to context, pick from breadcrumbs |
| `SPC u u/z/c/n` | undo tree, zen mode, sticky context, notification history |

**Git, debug, run, inspect**

| Keys | Action |
|---|---|
| `SPC g g` | lazygit |
| `SPC g v/q/h/H/S/l/s` | diff view, close, file history, repo history, pickaxe, commits, status |
| `SPC h s/r/p/b/B/d` | stage, reset, preview, blame line, blame, diff hunk |
| `SPC d b/B/l/c/C` | breakpoint, conditional, log, continue, to cursor |
| `SPC d o/i/O/I` | step over, into, out, instruction |
| `SPC d v/w/r/h/j/k/t/g` | panes, watch, REPL, value, frame down/up, stop, console |
| `SPC r r/t/s/a` | run task, task list, shell task, task action |
| `SPC i h/H/i/d/s/S` | hex, writable hex, headers, disasm, symbols, strings |
| `SPC n n/a/s` | notes, add location, scratch |
| `SPC u f/h/w/s/d/l` | toggle format on save, hints, wrap, spell, diagnostics, lines |

Completion: `Ctrl-y` accept, `Ctrl-n/p` move, `Ctrl-space` docs, `Ctrl-k` signature.
Changed from stock Vim: `s`/`S` (use `cl`/`cc`), `H`/`L` (screen top and bottom).

**`;;` in C, C++ and Rust.** In Insert mode, typing `;;` jumps to the end of the line
and adds a `;`. It leaves alone: `for (;;)`, `;;` inside a string, `;;` on a
comment-only line, lines already ending in `;`, `{`, `,` or `\`. A trailing
comment stays after the `;`. Inside a one-line block, `{ return a|}` becomes
`{ return a;}`. A single `;` shows up after your next key. Turn it off with
`smart_semicolon = false` in `lua/amir/user.lua`.

## 6. Troubleshooting
| Symptom | Fix |
|---|---|
| No highlighting | `tree-sitter --version` (0.26.1+), then `:TSInstallCore` |
| Parser build fails | `:TSInstallCore` again |
| No LSP | `:checkhealth amir`; tool must be on PATH; `:checkhealth vim.lsp` |
| C++ errors everywhere | missing `compile_commands.json` |
| rust-analyzer "outdated toolchain" | `rustup update` |
| Plugin errors after update | `:Lazy restore` |
| `Option` keys do nothing | enable Option as Meta/Alt in the terminal |
| Icons are boxes | select the Nerd Font |
| `vim.F.npcall` deprecation in `:checkhealth` | from dropbar, fzf-lua, overseer, rustaceanvim; removed only in Neovim 0.15 |
| Logs | `:messages`, `:log`, `:DapShowLog` |

## 7. Roll back
    rm -rf ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
    for d in ~/.config ~/.local/share ~/.local/state ~/.cache; do
      b=$(ls -d $d/nvim.bak-* 2>/dev/null | tail -1); [ -n "$b" ] && mv "$b" $d/nvim
    done
(The `rm` also deletes notes in `~/.local/share/nvim/notes`; copy them first.)
AMIR_EOF

cat > "$CFG/RESEARCH.md" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/after/ftplugin/asm.lua" <<'AMIR_EOF'
vim.bo.expandtab = false
vim.bo.tabstop = 8
vim.bo.shiftwidth = 8
vim.bo.smartindent = false
vim.bo.autoindent = true
AMIR_EOF

cat > "$CFG/after/ftplugin/c.lua" <<'AMIR_EOF'
require("amir.tools.semicolon").attach(0)
AMIR_EOF

cat > "$CFG/after/ftplugin/cpp.lua" <<'AMIR_EOF'
require("amir.tools.semicolon").attach(0)
AMIR_EOF

cat > "$CFG/after/ftplugin/cuda.lua" <<'AMIR_EOF'
require("amir.tools.semicolon").attach(0)
AMIR_EOF

cat > "$CFG/after/ftplugin/nasm.lua" <<'AMIR_EOF'
vim.bo.expandtab = false
vim.bo.tabstop = 8
vim.bo.shiftwidth = 8
vim.bo.smartindent = false
vim.bo.autoindent = true
vim.bo.commentstring = "; %s"
AMIR_EOF

cat > "$CFG/after/ftplugin/rust.lua" <<'AMIR_EOF'
-- A lone ' is normal in Rust (lifetimes): do not auto-pair it.
vim.keymap.set("i", "'", "'", { buffer = true })

require("amir.tools.semicolon").attach(0)
require("amir.rust_keys").source(0)
AMIR_EOF

cat > "$CFG/after/ftplugin/toml.lua" <<'AMIR_EOF'
if vim.fs.basename(vim.api.nvim_buf_get_name(0)) == "Cargo.toml" then
  require("amir.rust_keys").cargo_toml(0)
end
AMIR_EOF

cat > "$CFG/after/lsp/asm_lsp.lua" <<'AMIR_EOF'
return { filetypes = { "asm", "nasm", "vmasm" } }
AMIR_EOF

cat > "$CFG/after/lsp/basedpyright.lua" <<'AMIR_EOF'
-- Fallback when ty is absent.
return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff's job
      analysis = { typeCheckingMode = "standard", diagnosticMode = "openFilesOnly" },
    },
  },
}
AMIR_EOF

cat > "$CFG/after/lsp/bashls.lua" <<'AMIR_EOF'
return {
  settings = { bashIde = { shfmt = { path = "" } } }, -- formatting belongs to conform
}
AMIR_EOF

cat > "$CFG/after/lsp/clangd.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/after/lsp/lua_ls.lua" <<'AMIR_EOF'
return {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" } },
      telemetry = { enable = false },
    },
  },
}
AMIR_EOF

cat > "$CFG/after/lsp/ruff.lua" <<'AMIR_EOF'
return {}
AMIR_EOF

cat > "$CFG/after/lsp/ty.lua" <<'AMIR_EOF'
-- ty finds .venv and $VIRTUAL_ENV on its own. Per-project settings: ty.toml.
return {}
AMIR_EOF

cat > "$CFG/colors/everforest-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "everforest" } })
vim.o.background = "dark"
vim.cmd("runtime colors/everforest.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/everforest-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "everforest" } })
vim.o.background = "light"
vim.cmd("runtime colors/everforest.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/gruvbox-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "gruvbox.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/gruvbox.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/gruvbox-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "gruvbox.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/gruvbox.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/gruvbox-material-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "gruvbox-material" } })
vim.o.background = "dark"
vim.cmd("runtime colors/gruvbox-material.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/gruvbox-material-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "gruvbox-material" } })
vim.o.background = "light"
vim.cmd("runtime colors/gruvbox-material.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/onedark-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "onedark.nvim" } })
-- One Dark caches its palette, so reload it fresh like its own colors/onedark.lua does.
for name in pairs(package.loaded) do
  if name:match("onedark") then
    package.loaded[name] = nil
  end
end
vim.o.background = "dark"
require("onedark").setup({ style = "dark" })
require("onedark").colorscheme()
AMIR_EOF

cat > "$CFG/colors/onedark-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "onedark.nvim" } })
-- One Dark caches its palette, so reload it fresh like its own colors/onedark.lua does.
for name in pairs(package.loaded) do
  if name:match("onedark") then
    package.loaded[name] = nil
  end
end
vim.o.background = "light"
require("onedark").setup({ style = "light" })
require("onedark").colorscheme()
AMIR_EOF

cat > "$CFG/colors/selenized-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "solarized.nvim" } })
vim.o.background = "dark"
require("solarized").setup({ palette = "selenized" })
vim.cmd("runtime colors/solarized.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/selenized-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "solarized.nvim" } })
vim.o.background = "light"
require("solarized").setup({ palette = "selenized" })
vim.cmd("runtime colors/solarized.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/seoulbones-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/seoulbones.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/seoulbones-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/seoulbones.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/solarized-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "solarized.nvim" } })
vim.o.background = "dark"
require("solarized").setup({ palette = "solarized" })
vim.cmd("runtime colors/solarized.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/solarized-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "solarized.nvim" } })
vim.o.background = "light"
require("solarized").setup({ palette = "solarized" })
vim.cmd("runtime colors/solarized.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/solarized8-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "vim-solarized8" } })
vim.o.background = "dark"
vim.cmd("runtime colors/solarized8.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/solarized8-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "vim-solarized8" } })
vim.o.background = "light"
vim.cmd("runtime colors/solarized8.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/vscode-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "vscode.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/vscode.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/vscode-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "vscode.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/vscode.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/zenbones-dark.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "dark"
vim.cmd("runtime colors/zenbones.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/colors/zenbones-light.lua" <<'AMIR_EOF'
require("lazy").load({ plugins = { "zenbones.nvim" } })
vim.o.background = "light"
vim.cmd("runtime colors/zenbones.*") -- a nested :colorscheme is ignored by Neovim
AMIR_EOF

cat > "$CFG/docs/keys.md" <<'AMIR_EOF'
# Keys  ·  `SPC` = Space  ·  press `/` to search this page, `q` to close

## Move
| Keys | Action |
|---|---|
| `Ctrl-h/j/k/l` | window left, down, up, right |
| `Shift-h` `Shift-l` | previous, next file tab |
| `Option-1..9` | file tab by number |
| `s` `S` | jump anywhere, select syntax node |
| `]]` `[[` | next, previous use of the symbol |
| `]f [f ]k [k` | next/previous function, class |
| `]c [c` `]d [d` `]q [q` | change, diagnostic, quickfix |
| `[x` | up to the enclosing function |
| `SPC m 1..4`, `SPC 1..4` | set a pin, jump to it |

## Find and code
| Keys | Action |
|---|---|
| `SPC SPC` `SPC /` | files, grep |
| `SPC f s/S/r/d/D` | symbols, workspace symbols, references, diagnostics |
| `SPC f b/o/./m/h/c/k/t` | buffers, recent, resume, marks, help, commands, keymaps, to-do markers |
| `gd` `gD` `K` | definition, declaration, hover |
| `grr grn gra gri grt gO` | references, rename, action, implementation, type, outline |
| `SPC c i/o/t/T/s` | callers, callees, super/subtypes, source/header |
| `SPC c f/r/a` | format, rename, code action |
| `SPC s r` `SPC s w` | search and replace, replace word |
| `SPC x x/X/r/s` | problems (file, workspace), references, symbols |

## Edit
| Keys | Action |
|---|---|
| `;;` (Insert, C/C++/Rust) | jump to end of line and add `;` |
| `Ctrl-s` | save |
| `Option-j/k` | move line or selection |
| `gsa gsd gsr` | add, delete, replace surround |
| `gc` | comment |
| `af if ac ic aa ia` | function, class, parameter objects |
| `an` `in` | grow, shrink selection |
| `Q` | add a cursor, `Esc` clears |
| `SPC y/p/P` | clipboard yank, paste, paste over |

## Windows, tabs, workspaces
| Keys | Action |
|---|---|
| `SPC w i` | IDE layout (explorer, outline, terminal) |
| `SPC w z` | zoom window |
| `SPC w v/s/q/o/=` | split right, split below, close, only, equalise |
| `SPC w h/j/k/l` | swap file with neighbour |
| `SPC w H/J/K/L` | move window to an edge |
| `SPC w w` `SPC w t` | pick window, send to new workspace |
| `Option-arrows` | resize |
| `SPC e` `SPC E` `-` | explorer, reveal file, edit directory |
| `SPC o` | outline |
| `Ctrl-/` `SPC t t` `SPC t f` | bottom terminal, floating terminal |
| `SPC b j/x/p/o/h/l/s/d` | tab: jump, close by letter, pin, close others/left/right, sort, close |
| `Option-,` `Option-.` | move tab left, right |
| `SPC Tab n/Tab/p/q/o` | new, next, previous, close, only workspace |
| `SPC q q/s/l` | quit, save session, load session |

## Look
| Keys | Action |
|---|---|
| `SPC u t` | choose theme (live preview; default is VS Code Dark) |
| `SPC u L` | choose a light theme |
| `SPC u b` | flip between light and dark |
| `SPC u C` | clean mode: hide numbers, signs, tabs, breadcrumbs |
| `SPC u T` | transparent background |
| `SPC u z` | zen mode |
| `SPC ?` | this page |

## Git
| Keys | Action |
|---|---|
| `SPC g g` | lazygit |
| `SPC g v/q/h/H/S/l/s` | diff view, close, file history, repo history, pickaxe, commits, status |
| `SPC h s/r/p/b/B/d` | stage, reset, preview, blame line, blame, diff hunk |

## Debug, test, run
| Keys | Action |
|---|---|
| `SPC d b/B/l/c/C` | breakpoint, conditional, log, continue, to cursor |
| `SPC d o/i/O/I` | step over, into, out, instruction |
| `SPC d v/w/r/h/j/k/t/g` | panes, watch, REPL, value, frame down/up, stop, console |
| `SPC T n/f/a/d/l/s/o/x` | test nearest, file, all, debug, last, summary, output, stop |
| `SPC r r/t/s/a` | run task, task list, shell task, task action |

## Rust (`SPC R`)
| Keys | Action |
|---|---|
| `r l t T d` | runnables, run last, testables, tests for item, debuggables |
| `b B c k n w` | build, release, check, clippy, nextest, bacon |
| `a h m e D` | code actions, hover actions, expand macro, explain error, full diagnostic |
| `o C p` | docs.rs, Cargo.toml, parent module |
| `j u i s F` | join lines, move item up/down, structural replace, format package |
| `x H I y R` | expand crate, HIR, MIR, syntax tree, reload |
| `A N G M L O` | audit, deny, geiger, Miri, coverage, outdated |
| In Cargo.toml: `v f d u U a h r o` | versions, features, dependencies, update, upgrade, upgrade all, homepage, repository, docs |

## Binary and notes
| Keys | Action |
|---|---|
| `SPC i h/H/i/d/s/S` | hex, writable hex, headers, disassemble, symbols, strings |
| `SPC n n/a/s` | notes, add location to notes, scratch |

## Toggles (`SPC u`)
`f` format on save · `h` inlay hints · `w` wrap · `s` spell · `d` diagnostics · `l` diagnostic lines · `c` sticky context · `u` undo tree · `n` notification history
AMIR_EOF

cat > "$CFG/examples/asm-lsp.toml" <<'AMIR_EOF'
# Copy to <project>/.asm-lsp.toml and adjust.
# For Apple Silicon sources use "arm64"; for x86 targets use "x86-64".
[default_config]
assembler = "gas"
instruction_set = "arm64"
AMIR_EOF

cat > "$CFG/examples/ghostty.conf" <<'AMIR_EOF'
# ~/.config/ghostty/config
font-family = JetBrainsMono Nerd Font
font-size = 14
macos-option-as-alt = true
window-padding-x = 4
# Optional: pairs with SPC u T (transparent background in Neovim)
# background-opacity = 0.92
# background-blur-radius = 20
AMIR_EOF

cat > "$CFG/init.lua" <<'AMIR_EOF'
-- Entry point. Load order matters and is kept explicit here.
if vim.fn.has("nvim-0.12") == 0 then
  vim.api.nvim_echo({ { "This config needs Neovim 0.12 or newer.\n", "ErrorMsg" } }, true, {})
  return
end

vim.loader.enable()

-- Leaders must exist before any plugin spec creates a mapping.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("amir.trust") -- first: decides what is allowed to run at all
require("amir.options")
require("amir.diagnostics")
require("amir.lazy")
require("amir.themes").load() -- saved choice, else the default in lua/amir/user.lua
require("amir.keymaps")
require("amir.autocmds")
AMIR_EOF

cat > "$CFG/lazy-lock.json" <<'AMIR_EOF'
{
  "aerial.nvim": { "branch": "master", "commit": "2f9fb98946b915c327e6d918508af53d59d9952a" },
  "barbar.nvim": { "branch": "master", "commit": "337ecfadb8bf005050990bf2f624dc4fc828dabd" },
  "blink.cmp": { "branch": "main", "commit": "78336bc89ee5365633bcf754d93df01678b5c08f" },
  "catppuccin": { "branch": "main", "commit": "edefef779ab08ce1a4a404713e3012b0d202bd35" },
  "conform.nvim": { "branch": "master", "commit": "d016443b1275c990cb7b278777e1129ee403191f" },
  "crates.nvim": { "branch": "main", "commit": "7039bc1d130e424232a7aa64ceddb170a154ff5b" },
  "diffview-plus.nvim": { "branch": "main", "commit": "a64565c39065e0e665766c3bac535ee8dfb3b2d0" },
  "dropbar.nvim": { "branch": "master", "commit": "3b82a6fe9a3b600c7f897df90a562ff44f58f4f5" },
  "everforest": { "branch": "master", "commit": "755cfac99d7390ca5c23de120a5145267e73f496" },
  "flash.nvim": { "branch": "main", "commit": "5f0f270fdc7c5b0c21d903ee85b9cb06f2ac636a" },
  "friendly-snippets": { "branch": "main", "commit": "7a1c9f7897a4eb078b157a04c7af81e5869215b1" },
  "fzf-lua": { "branch": "main", "commit": "95fc5ce26f6be47d54817574589f91c3306dbbe2" },
  "gitsigns.nvim": { "branch": "main", "commit": "18afa45c4ca6dc8aaf6dacaca7559fc5c290cb48" },
  "grug-far.nvim": { "branch": "main", "commit": "91b7e58b6ffc6ddad5acb7a7c1df21257724449e" },
  "gruvbox-material": { "branch": "master", "commit": "831b471aa32642bbe0ee746bb972759176ef9383" },
  "gruvbox.nvim": { "branch": "main", "commit": "48262cda6a8a921b159c8ec3e21b48ccd870b7b2" },
  "kanagawa.nvim": { "branch": "master", "commit": "bb85e4bfc8d89b0e62c8fa53ccdd13d12e2f77b3" },
  "lazy.nvim": { "branch": "main", "commit": "85c7ff3711b730b4030d03144f6db6375044ae82" },
  "lualine.nvim": { "branch": "master", "commit": "221ce6b2d999187044529f49da6554a92f740a96" },
  "mason.nvim": { "branch": "main", "commit": "2a6940af80375532e5e9e7c1f2fc6319a1b7a69d" },
  "mini.nvim": { "branch": "main", "commit": "074335cd1d1877d67b4458c3b6a149bb606bfe75" },
  "neotest": { "branch": "master", "commit": "27bf921498043f7ecd821d6db68d05de244bbd02" },
  "neotest-python": { "branch": "master", "commit": "1b56ca4ba51c6014f986d6548ee629bdc95589d1" },
  "nightfox.nvim": { "branch": "main", "commit": "4dacd3f0185a2227bdf3b6c0975a8f0bf87cac9a" },
  "nvim-dap": { "branch": "master", "commit": "844fb68fb8716fb85e68e133668f4f195ac7aa5f" },
  "nvim-dap-view": { "branch": "main", "commit": "d5ba32a83475da3be4d99654f6149903ade0ddcf" },
  "nvim-lspconfig": { "branch": "master", "commit": "6b6f65de414c5e5962ce4f68e2a73bb4affcf334" },
  "nvim-nio": { "branch": "master", "commit": "edcc181a875301dd21840189aa2f2f9ad69fc172" },
  "nvim-tree.lua": { "branch": "master", "commit": "61f0f36f1bca2447b5c96b7e147c20ad5aa53a70" },
  "nvim-treesitter": { "branch": "main", "commit": "194492ac65136f5ad94e1815624cc8c2c59851c1" },
  "nvim-treesitter-context": { "branch": "master", "commit": "67f432e59ebddc2a65535b81750cb68e73d11e01" },
  "nvim-treesitter-textobjects": { "branch": "main", "commit": "5c7b0263797dfd1bd6202f2b219f3b53a80b2187" },
  "oil.nvim": { "branch": "master", "commit": "4111fbea7a68b1f64527f3e531f78be895b286ee" },
  "onedark.nvim": { "branch": "master", "commit": "d2f3498662c69e5853a0a628160a979eba0b3d56" },
  "onedarkpro.nvim": { "branch": "main", "commit": "24c806cb85c1f84d9faaff457cf7aa87c685a070" },
  "overseer.nvim": { "branch": "master", "commit": "7ce566643eab52317c8444ccb99e812da0f85b20" },
  "quicker.nvim": { "branch": "master", "commit": "1f2d24cba52d2cd6ab48a99a8a62df7e67a9cb69" },
  "rainbow-delimiters.nvim": { "branch": "master", "commit": "65734f76783705255d9ede8a6e4692e1572801a5" },
  "render-markdown.nvim": { "branch": "main", "commit": "d0eec75532054052517b493f70d9e804fb40a35c" },
  "rose-pine": { "branch": "main", "commit": "ff483051a47e27d84bdef47703538df1ed9f4a47" },
  "rustaceanvim": { "branch": "main", "commit": "df10b902a13c4dc4283370c8b1f894dee52c4c7f" },
  "scope.nvim": { "branch": "main", "commit": "d7b7e315975dee119248b818ed6785180b27c1f0" },
  "smart-splits.nvim": { "branch": "master", "commit": "6bca1b7ce2760d43e1cb0dc1d546184b4b67d373" },
  "smear-cursor.nvim": { "branch": "main", "commit": "ddd99b36308bcbe67c507e388423d779107f2bd5" },
  "snacks.nvim": { "branch": "main", "commit": "c3c86b1f7bd0b5da81f04d6a36b137ae50f2f44e" },
  "solarized.nvim": { "branch": "main", "commit": "a8085e29883ddcfb39bd46197eb32ef00df05368" },
  "tiny-inline-diagnostic.nvim": { "branch": "main", "commit": "02804864ff560cf99be11ba4e5a0a7ef62f8593b" },
  "tokyonight.nvim": { "branch": "main", "commit": "d22bc9dfa46761758f9e6a92cec6b490a78f49f8" },
  "trouble.nvim": { "branch": "main", "commit": "2013559c707ee997a205b29fb21cdde058bb9ad7" },
  "vim-solarized8": { "branch": "master", "commit": "4433b4411de92b2446a4d32f0d8bf1b25c476bf9" },
  "vscode.nvim": { "branch": "main", "commit": "a2aee499c7276228956eee6313b60639ea37a741" },
  "zenbones.nvim": { "branch": "main", "commit": "8304d8df9b823ff11e103afa62f38c39f534abe6" }
}
AMIR_EOF

cat > "$CFG/lua/amir/autocmds.lua" <<'AMIR_EOF'
local group = vim.api.nvim_create_augroup("amir", { clear = true })
local function on(event, opts)
  opts.group = group
  vim.api.nvim_create_autocmd(event, opts)
end

on("TextYankPost", {
  callback = function()
    -- 0.13 renamed on_yank to hl_op.
    local highlight = vim.hl.hl_op or vim.hl.on_yank
    highlight()
  end,
})

on("BufReadPost", {
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) and vim.bo[ev.buf].filetype ~= "gitcommit" then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Executables opened by accident must not be rewritten as text.
on("BufReadPost", {
  callback = function(ev)
    local f = io.open(ev.match, "rb")
    if not f then
      return
    end
    local head = f:read(1024) or ""
    f:close()
    local magic = head:sub(1, 4)
    local known = magic == "\127ELF" or magic == "\207\250\237\254" or magic == "\202\254\186\190" or head:sub(1, 2) == "MZ"
    if known and head:find("\0", 1, true) then
      vim.bo[ev.buf].readonly = true
      vim.bo[ev.buf].modifiable = false
      vim.bo[ev.buf].swapfile = false
      vim.schedule(function()
        vim.notify("Executable file: read-only. Use :Hex, :BinInfo or :Disasm")
      end)
    end
  end,
})

on("BufWritePre", {
  callback = function(ev)
    if not ev.match:match("^%w+://") then
      vim.fn.mkdir(vim.fn.fnamemodify(ev.match, ":p:h"), "p")
    end
  end,
})

on("FileType", {
  pattern = { "help", "qf", "checkhealth" },
  callback = function(ev)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true, desc = "Close" })
  end,
})

-- Keep splits balanced when the terminal window changes size.
on("VimResized", {
  callback = function()
    local tab = vim.api.nvim_get_current_tabpage()
    vim.cmd("tabdo wincmd =")
    vim.api.nvim_set_current_tabpage(tab)
  end,
})

-- :q on the last editor window also closes the sidebars.
on("QuitPre", {
  callback = function()
    local editors = 0
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      local ft = vim.bo[buf].filetype
      if vim.api.nvim_win_get_config(win).relative == "" and ft ~= "NvimTree" and ft ~= "aerial" and vim.bo[buf].buftype ~= "terminal" then
        editors = editors + 1
      end
    end
    if editors <= 1 and vim.bo.buftype == "" then
      require("amir.tools.layout").close_sidebars()
      require("amir.tools.terminal").close()
    end
  end,
})

-- A cleaner look: the cursor line only in the window you are working in.
on({ "WinEnter", "VimEnter" }, {
  callback = function()
    if vim.bo.buftype == "" then
      vim.wo.cursorline = not vim.g.amir_clean
    end
  end,
})
on("WinLeave", {
  callback = function()
    vim.wo.cursorline = false
  end,
})

require("amir.tools.look").setup()
require("amir.tools.hex").setup()
require("amir.tools.binary").setup()
AMIR_EOF

cat > "$CFG/lua/amir/diagnostics.lua" <<'AMIR_EOF'
vim.diagnostic.config({
  severity_sort = true,
  update_in_insert = false,
  underline = true,
  virtual_text = false, -- drawn by tiny-inline-diagnostic
  float = { border = "rounded", source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "E",
      [vim.diagnostic.severity.WARN] = "W",
      [vim.diagnostic.severity.INFO] = "I",
      [vim.diagnostic.severity.HINT] = "H",
    },
  },
})
AMIR_EOF

cat > "$CFG/lua/amir/health.lua" <<'AMIR_EOF'
-- :checkhealth amir
local M = {}
local util = require("amir.util")

local function need(names, why, level)
  local found = util.first_exe(names)
  if found then
    vim.health.ok(names[1] .. ": " .. found)
  else
    vim.health[level or "warn"](names[1] .. " not found (" .. why .. ")")
  end
end

function M.check()
  vim.health.start("amir: core")
  if vim.g.untrusted then
    vim.health.warn("untrusted mode is active")
  end
  need({ "git" }, "plugin installation", "error")
  need({ "rg" }, "project grep", "error")
  need({ "fzf" }, "pickers", "error")
  need({ "fd", "fdfind" }, "faster file listing")
  need({ "curl" }, "parser and binary downloads", "error")
  need({ "tree-sitter" }, "parser builds; needs 0.26.1+")
  need({ "cc", "gcc", "clang" }, "parser builds", "error")

  vim.health.start("amir: language servers")
  need({ "clangd" }, "C/C++")
  need({ "rust-analyzer" }, "Rust: rustup component add rust-analyzer")
  need({ "ty", "basedpyright-langserver" }, "Python types")
  need({ "ruff" }, "Python lint and format")
  need({ "bash-language-server" }, "shell")
  need({ "lua-language-server" }, "Lua")
  need({ "asm-lsp" }, "assembly hover and completion")

  vim.health.start("amir: Rust tools")
  need({ "cargo" }, "Rust: install rustup")
  need({ "taplo" }, "TOML language server")
  need({ "codelldb" }, "better Rust debugging: :MasonInstall codelldb")
  for _, tool in ipairs({ "nextest", "audit", "deny", "expand", "llvm-cov", "asm", "fuzz", "outdated", "geiger" }) do
    need({ "cargo-" .. tool }, "optional cargo subcommand")
  end
  need({ "bacon" }, "optional background checker")
  need({ "samply" }, "optional profiler")

  vim.health.start("amir: formatters and linters")
  need({ "clang-format" }, "C/C++ formatting")
  need({ "rustfmt" }, "Rust formatting")
  need({ "stylua" }, "Lua formatting")
  need({ "shfmt" }, "shell formatting")
  need({ "shellcheck" }, "shell diagnostics")

  vim.health.start("amir: debugging and binary tools")
  if util.lldb_dap() then
    vim.health.ok("lldb-dap: " .. util.lldb_dap())
  else
    vim.health.warn("lldb-dap not found (C/C++/Rust debugging with LLDB)")
  end
  need({ "gdb" }, "GDB DAP needs 14.1+; optional on macOS")
  need({ "debugpy-adapter" }, "Python debugging; or `python3 -m debugpy`")
  need({ "cmake" }, "CMake tasks")
  need({ "xxd" }, ":Hex")
  need({ "objdump", "llvm-objdump" }, ":Disasm")
  need({ "readelf", "otool" }, ":BinInfo")
  need({ "r2" }, "optional :R2")
  need({ "lazygit" }, "optional <leader>gg")
  if require("amir.user").icons then
    vim.health.info("Icons are on: select a Nerd Font in your terminal, or set icons = false in lua/amir/user.lua")
  end
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/keymaps.lua" <<'AMIR_EOF'
-- Editor-level mappings. Plugin mappings live next to their plugin spec.
-- Neovim defaults are kept: K, grn, gra, grr, gri, grt, gO, gc, [d ]d, [q ]q,
-- an/in (syntax selection) and Q (multiple cursors).
local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

-- Everyday editing -----------------------------------------------------------
-- Esc clears search highlight and, on 0.13, extra cursors (<C-l> moves windows here).
map("n", "<Esc>", function()
  vim.cmd("nohlsearch")
  vim.cmd("diffupdate")
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("nvim.multicursor"), 0, -1)
end, "Clear highlights and cursors")
map({ "n", "i", "x" }, "<C-s>", "<cmd>update<cr><Esc>", "Save")
map("x", "<", "<gv", "Indent left")
map("x", ">", ">gv", "Indent right")
map("n", "<A-j>", "<cmd>move .+1<cr>==", "Move line down")
map("n", "<A-k>", "<cmd>move .-2<cr>==", "Move line up")
map("x", "<A-j>", ":move '>+1<cr>gv=gv", "Move selection down")
map("x", "<A-k>", ":move '<-2<cr>gv=gv", "Move selection up")
map("n", "<C-d>", "<C-d>zz", "Half page down")
map("n", "<C-u>", "<C-u>zz", "Half page up")
map("n", "n", "nzzzv", "Next match")
map("n", "N", "Nzzzv", "Previous match")

map({ "n", "x" }, "<leader>y", '"+y', "Yank to system clipboard")
map({ "n", "x" }, "<leader>p", '"+p', "Paste from system clipboard")
map("x", "<leader>P", '"_dP', "Paste over, keep register")

-- Windows ----------------------------------------------------------------------
map("n", "<leader>wv", "<C-w>v", "Split right")
map("n", "<leader>ws", "<C-w>s", "Split below")
map("n", "<leader>wq", "<C-w>q", "Close window")
map("n", "<leader>wo", "<C-w>o", "Only this window")
map("n", "<leader>w=", "<C-w>=", "Equal sizes")
for key, side in pairs({ H = "far left", J = "bottom", K = "top", L = "far right" }) do
  map("n", "<leader>w" .. key, "<C-w>" .. key, "Move window to " .. side)
end
map("n", "<leader>ww", function()
  local win = Snacks.picker.util.pick_win()
  if win then
    vim.api.nvim_set_current_win(win)
  end
end, "Pick a window")
map("n", "<leader>wt", "<C-w>T", "Move window to its own workspace")

-- Workspaces (Vim tab pages) ---------------------------------------------------
map("n", "<leader><Tab>n", "<cmd>tabnew<cr>", "New workspace")
map("n", "<leader><Tab><Tab>", "<cmd>tabnext<cr>", "Next workspace")
map("n", "<leader><Tab>p", "<cmd>tabprevious<cr>", "Previous workspace")
map("n", "<leader><Tab>q", "<cmd>tabclose<cr>", "Close workspace")
map("n", "<leader><Tab>o", "<cmd>tabonly<cr>", "Only this workspace")

map("n", "<leader>ut", function()
  require("amir.themes").pick()
end, "Choose theme")
map("n", "<leader>uL", function()
  require("amir.themes").pick("light")
end, "Choose a light theme")
map("n", "<leader>ub", function()
  require("amir.themes").flip()
end, "Flip light / dark")
map("n", "<leader>uC", function()
  require("amir.tools.look").clean()
end, "Clean mode")
map("n", "<leader>uT", function()
  require("amir.tools.look").transparent()
end, "Transparent background")
map("n", "<leader>?", function()
  require("amir.tools.look").keys()
end, "All keys")

map("n", "<leader>wz", function()
  MiniMisc.zoom()
end, "Zoom window")
map("n", "<leader>wi", function()
  require("amir.tools.layout").ide()
end, "Toggle IDE layout")

-- Pins -------------------------------------------------------------------------
-- Four pins for the places you keep returning to (global marks A-D).
for i, mark in ipairs({ "A", "B", "C", "D" }) do
  map("n", "<leader>m" .. i, "m" .. mark, "Pin " .. i .. " here")
  map("n", "<leader>" .. i, function()
    if not pcall(vim.cmd.normal, { "`" .. mark, bang = true }) then
      vim.notify("Pin " .. i .. " is not set")
    end
  end, "Jump to pin " .. i)
end

map("n", "<leader>qq", "<cmd>confirm qall<cr>", "Quit Neovim")

-- Diagnostics ------------------------------------------------------------------
map("n", "<leader>xq", function()
  local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
  vim.cmd(open and "cclose" or "copen")
end, "Toggle quickfix")

-- Toggles ----------------------------------------------------------------------
map("n", "<leader>uw", "<cmd>set wrap!<cr>", "Toggle wrap")
map("n", "<leader>us", "<cmd>set spell!<cr>", "Toggle spell")
map("n", "<leader>ud", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, "Toggle diagnostics")
map("n", "<leader>ul", function()
  local on = not vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({ virtual_lines = on and { current_line = true } or false })
end, "Toggle diagnostic virtual lines")
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, "Toggle inlay hints")

-- Pro toggles ------------------------------------------------------------------
map("n", "<leader>uu", function()
  vim.cmd.packadd("nvim.undotree")
  vim.cmd.Undotree()
end, "Undo tree")
map("n", "<leader>uz", function()
  Snacks.zen()
end, "Zen mode")
map("n", "<leader>un", function()
  Snacks.notifier.show_history()
end, "Notification history")

-- Terminal ---------------------------------------------------------------------
local terminal = require("amir.tools.terminal")
map("t", "<Esc><Esc>", [[<C-\><C-n>]], "Leave terminal mode")
map("n", "<leader>tt", function()
  terminal.toggle()
end, "Bottom terminal")
for _, key in ipairs({ "<C-/>", "<C-_>" }) do
  map({ "n", "t" }, key, function()
    terminal.toggle()
  end, "Bottom terminal")
end
map("n", "<leader>tf", function()
  terminal.float({ vim.o.shell })
end, "Floating terminal")
map("n", "<leader>gg", function()
  if vim.g.untrusted then
    return vim.notify("Git tools are off in untrusted mode", vim.log.levels.WARN)
  end
  if vim.fn.executable("lazygit") == 0 then
    return vim.notify("lazygit is not installed", vim.log.levels.WARN)
  end
  Snacks.lazygit()
end, "Lazygit")

vim.api.nvim_create_user_command("GdbTerm", function(o)
  terminal.run({ "gdb", "-q", "--args", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "GDB in a terminal split" })
vim.api.nvim_create_user_command("Lldb", function(o)
  terminal.run({ "lldb", "--", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "LLDB in a terminal split" })
vim.api.nvim_create_user_command("R2", function(o)
  terminal.run({ "r2", unpack(o.fargs) })
end, { nargs = "+", complete = "file", desc = "radare2 in a terminal split" })

-- Binary inspection, notes, sessions -------------------------------------------
local binary = require("amir.tools.binary")
map("n", "<leader>ih", "<cmd>Hex<cr>", "Hex view (read-only)")
map("n", "<leader>iH", "<cmd>Hex!<cr>", "Hex view (writable)")
map("n", "<leader>ii", binary.info, "Binary headers")
map("n", "<leader>id", binary.disasm, "Disassemble")
map("n", "<leader>is", binary.symbols, "Symbols (nm)")
map("n", "<leader>iS", binary.strings, "Strings with offsets")

local notes = require("amir.tools.notes")
map("n", "<leader>nn", notes.open, "Project notes")
map({ "n", "x" }, "<leader>na", notes.add, "Add location to notes")
map("n", "<leader>ns", notes.scratch, "Scratch buffer")

local session = require("amir.tools.session")
map("n", "<leader>qs", session.save, "Save session for this directory")
map("n", "<leader>ql", session.load, "Load session for this directory")
AMIR_EOF

cat > "$CFG/lua/amir/lazy.lua" <<'AMIR_EOF'
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  if vim.g.untrusted then
    return -- never fetch code during an untrusted session
  end
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({ { "Could not clone lazy.nvim:\n" .. out, "ErrorMsg" } }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "amir.plugins" } },
  -- Default is true: lazy.nvim would pick up a .lazy.lua from the working directory.
  local_spec = false,
  rocks = { enabled = false },
  checker = { enabled = false }, -- update on purpose, not in the background
  change_detection = { enabled = false },
  install = { missing = not vim.g.untrusted },
  performance = {
    rtp = { disabled_plugins = { "netrwPlugin", "tutor", "tohtml" } },
  },
  ui = {
    icons = {
      cmd = "cmd",
      config = "cfg",
      event = "ev",
      ft = "ft",
      init = "init",
      keys = "key",
      plugin = "plg",
      runtime = "rt",
      require = "req",
      source = "src",
      start = "start",
      task = "task",
      lazy = "lazy",
    },
  },
})
AMIR_EOF

cat > "$CFG/lua/amir/options.lua" <<'AMIR_EOF'
local o = vim.o

o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
vim.opt.shortmess:append({ W = true, I = true, c = true, C = true }) -- fewer prompts and messages
o.scrolloff = 4
o.sidescrolloff = 8
o.wrap = false
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.confirm = true
o.updatetime = 250
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.foldlevel = 99
o.foldlevelstart = 99
o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

if not vim.g.untrusted then
  o.undofile = true
end

-- 'clipboard' is deliberately left empty. Use <leader>y / <leader>p for the system
-- clipboard. Over SSH with no clipboard tool, Neovim then falls back to OSC 52.

-- Cursor: block in Normal and Visual, underline in Insert.
vim.o.guicursor = "n-v-ve-c-sm:block,i-ci:hor20,r-cr-o:hor10,t:block-blinkon500-blinkoff500-TermCursor"

o.termguicolors = true
o.laststatus = 3 -- one status line for the whole window
o.showmode = false -- the status line shows the mode
o.showtabline = 2
o.winborder = "rounded"
o.pumheight = 12
o.mouse = "a"
vim.opt.fillchars = { eob = " ", fold = " ", diff = "╱" }

-- Homebrew, uv and rustup locations, so tools are found however nvim was started.
for _, dir in ipairs({ "/opt/homebrew/bin", "/opt/homebrew/opt/rustup/bin", "~/.cargo/bin", "~/.local/bin" }) do
  dir = vim.fn.expand(dir)
  if vim.uv.fs_stat(dir) and not (":" .. vim.env.PATH .. ":"):find(":" .. dir .. ":", 1, true) then
    vim.env.PATH = dir .. ":" .. vim.env.PATH
  end
end

-- Tools installed by :Mason are found without loading Mason at startup.
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if vim.uv.fs_stat(mason_bin) then
  vim.env.PATH = mason_bin .. ":" .. vim.env.PATH
end

vim.filetype.add({
  extension = { nasm = "nasm", S = "asm", ld = "ld", lds = "ld" },
  filename = { [".gdbinit"] = "gdb", [".lldbinit"] = "lldb" },
})

-- Providers for remote plugins are unused; skipping their probes saves startup time.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0
AMIR_EOF

cat > "$CFG/lua/amir/plugins/completion.lua" <<'AMIR_EOF'
return {
  {
    "saghen/blink.cmp",
    version = "1.*", -- stable line; v2 is still making breaking changes
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      -- <C-y> accept, <C-n>/<C-p> select, <C-space> docs, <C-k> signature
      keymap = { preset = "default" },
      completion = { documentation = { auto_show = true, auto_show_delay_ms = 300 } },
      signature = { enabled = true },
      sources = { default = { "lsp", "path", "snippets", "buffer" } },
      fuzzy = { implementation = "prefer_rust_with_warning" },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/dap.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/lua/amir/plugins/editing.lua" <<'AMIR_EOF'
local user = require("amir.user")

local function clues()
  local clue = require("mini.clue")
  local triggers = {
    { mode = "i", keys = "<C-x>" },
    { mode = "i", keys = "<C-r>" },
    { mode = "c", keys = "<C-r>" },
    { mode = "n", keys = "<C-w>" },
  }
  for _, keys in ipairs({ "<Leader>", "g", "z", "[", "]", "'", "`", '"' }) do
    triggers[#triggers + 1] = { mode = "n", keys = keys }
    triggers[#triggers + 1] = { mode = "x", keys = keys }
  end
  local groups = {}
  for keys, desc in pairs({
    b = "buffer",
    c = "code",
    d = "debug",
    f = "find",
    g = "git",
    h = "hunk",
    i = "inspect binary",
    m = "pin",
    n = "notes",
    q = "quit / session",
    r = "run",
    t = "terminal",
    u = "toggle",
    w = "window",
    ["<Tab>"] = "workspaces",
    R = "rust",
    s = "search / replace",
    T = "test",
    x = "diagnostics",
  }) do
    groups[#groups + 1] = { mode = "n", keys = "<Leader>" .. keys, desc = "+" .. desc }
  end
  clue.setup({
    triggers = triggers,
    clues = {
      groups,
      clue.gen_clues.builtin_completion(),
      clue.gen_clues.g(),
      clue.gen_clues.marks(),
      clue.gen_clues.registers(),
      clue.gen_clues.windows(),
      clue.gen_clues.z(),
      clue.gen_clues.square_brackets(),
    },
    window = { delay = 200, config = { width = "auto" } },
  })
end

return {
  {
    "nvim-mini/mini.nvim",
    lazy = false,
    priority = 900, -- after the colorscheme, before anything that wants icons
    config = function()
      require("mini.icons").setup({ style = user.icons and "glyph" or "ascii" })
      if user.icons then
        MiniIcons.mock_nvim_web_devicons()
      end
      require("mini.misc").setup()
      require("mini.pairs").setup()
      require("mini.surround").setup({
        mappings = { add = "gsa", delete = "gsd", replace = "gsr", find = "gsf", find_left = "gsF", highlight = "gsh" },
      })
      local hi = require("mini.hipatterns")
      local function word(w, group)
        return { pattern = "%f[%w]()" .. w .. "()%f[%W]", group = group }
      end
      hi.setup({
        highlighters = {
          fixme = word("FIXME", "MiniHipatternsFixme"),
          hack = word("HACK", "MiniHipatternsHack"),
          xxx = word("XXX", "MiniHipatternsHack"),
          todo = word("TODO", "MiniHipatternsTodo"),
          note = word("NOTE", "MiniHipatternsNote"),
          hex_color = hi.gen_highlighter.hex_color(),
        },
      })
      clues()
    end,
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/format.lua" <<'AMIR_EOF'
-- Format on save only where the project says how it wants to be formatted. This
-- avoids large unrelated diffs while auditing other people's code.
local markers = {
  c = { ".clang-format", "_clang-format" },
  cpp = { ".clang-format", "_clang-format" },
  rust = { "Cargo.toml", "rustfmt.toml", ".rustfmt.toml" },
  python = { "ruff.toml", ".ruff.toml", "pyproject.toml" },
  lua = { "stylua.toml", ".stylua.toml" },
  sh = { ".editorconfig" },
  bash = { ".editorconfig" },
}

return {
  {
    "stevearc/conform.nvim",
    cond = not vim.g.untrusted,
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "x" },
        desc = "Format",
      },
      {
        "<leader>uf",
        function()
          vim.g.autoformat = vim.g.autoformat == false
          vim.notify("Format on save: " .. (vim.g.autoformat and "on" or "off"))
        end,
        desc = "Toggle format on save",
      },
    },
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        rust = { "rustfmt" },
        python = { "ruff_format" },
        lua = { "stylua" },
        sh = { "shfmt" },
        bash = { "shfmt" },
      },
      format_on_save = function(buf)
        local wanted = markers[vim.bo[buf].filetype]
        if vim.g.autoformat == false or not wanted or not vim.fs.root(buf, wanted) then
          return
        end
        return { timeout_ms = 2000, lsp_format = "never" }
      end,
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/git.lua" <<'AMIR_EOF'
local trusted = not vim.g.untrusted -- repo Git config can run programs (core.fsmonitor)

return {
  {
    "lewis6991/gitsigns.nvim",
    cond = trusted,
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
        end
        for lhs, dir in pairs({ ["]c"] = "next", ["[c"] = "prev" }) do
          map("n", lhs, function()
            if vim.wo.diff then
              vim.cmd.normal({ lhs, bang = true })
            else
              gs.nav_hunk(dir)
            end
          end, dir .. " hunk")
        end
        map("n", "<leader>hs", gs.stage_hunk, "Stage / unstage hunk")
        map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
        map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
        map("n", "<leader>hb", function()
          gs.blame_line({ full = true })
        end, "Blame line")
        map("n", "<leader>hB", gs.blame, "Blame buffer")
        map("n", "<leader>hd", gs.diffthis, "Diff against index")
      end,
    },
  },
  {
    "dlyongemallo/diffview-plus.nvim", -- maintained fork of sindrets/diffview.nvim
    cond = trusted,
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>gv", "<cmd>DiffviewOpen<cr>", desc = "Review changes / resolve conflicts" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diff view" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>gh", ":DiffviewFileHistory<cr>", mode = "x", desc = "Range history" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Repository history" },
      {
        "<leader>gS",
        function()
          local pattern = vim.fn.input("History of changes matching: ", vim.fn.expand("<cword>"))
          if pattern ~= "" then
            vim.cmd({ cmd = "DiffviewFileHistory", args = { "-G" .. pattern:gsub(" ", "\\ ") } })
          end
        end,
        desc = "Pickaxe: when did this change",
      },
      { "<leader>gl", "<cmd>FzfLua git_commits<cr>", desc = "Commits" },
      { "<leader>gs", "<cmd>FzfLua git_status<cr>", desc = "Status" },
    },
    opts = { use_icons = false },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/lsp.lua" <<'AMIR_EOF'
-- Server settings live in after/lsp/<name>.lua. Here we only decide what to enable.
local function on_attach(ev)
  local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
  end
  -- Buffer-local, so filetype plugins (Rust's own ]] and [[) do not win.
  map("]]", function()
    Snacks.words.jump(vim.v.count1, true)
  end, "Next reference")
  map("[[", function()
    Snacks.words.jump(-vim.v.count1, true)
  end, "Previous reference")
  map("gd", vim.lsp.buf.definition, "Definition")
  map("gD", vim.lsp.buf.declaration, "Declaration")
  map("<leader>cr", vim.lsp.buf.rename, "Rename")
  map("<leader>ca", vim.lsp.buf.code_action, "Code action")
  map("<leader>cR", vim.lsp.buf.references, "References to quickfix")
  map("<leader>ci", vim.lsp.buf.incoming_calls, "Incoming calls")
  map("<leader>co", vim.lsp.buf.outgoing_calls, "Outgoing calls")
  map("<leader>ct", function()
    vim.lsp.buf.typehierarchy("supertypes")
  end, "Supertypes")
  map("<leader>cT", function()
    vim.lsp.buf.typehierarchy("subtypes")
  end, "Subtypes")
  map("<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "LSP status")
  if client.name == "clangd" then
    map("<leader>cs", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source / header")
  end
  if client.name == "ruff" then
    client.server_capabilities.hoverProvider = false -- hover comes from the type server
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    cond = not vim.g.untrusted,
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "saghen/blink.cmp" }, -- registers completion capabilities
    config = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("amir_lsp", { clear = true }),
        callback = on_attach,
      })
      -- Exactly one Python type server: ty, else basedpyright.
      local python = vim.fn.executable("ty") == 1 and { "ty", "ty" } or { "basedpyright", "basedpyright-langserver" }
      local servers = {
        { "clangd", "clangd" },
        python,
        { "ruff", "ruff" },
        { "bashls", "bash-language-server" },
        { "lua_ls", "lua-language-server" },
        { "asm_lsp", "asm-lsp" },
        -- rust-analyzer is owned by rustaceanvim; do not enable it here.
      }
      for _, server in ipairs(servers) do
        if vim.fn.executable(server[2]) == 1 then
          vim.lsp.enable(server[1])
        end
      end
    end,
  },
  {
    "mason-org/mason.nvim",
    cond = not vim.g.untrusted,
    cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonLog" },
    opts = { PATH = "skip" }, -- PATH is handled in options.lua
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/navigation.lua" <<'AMIR_EOF'
local function fzf(picker, opts)
  return function()
    require("fzf-lua")[picker](opts)
  end
end

return {
  {
    "ibhagwan/fzf-lua",
    cmd = "FzfLua",
    -- Use the picker for every "choose one" prompt (debug configs, code actions).
    init = function()
      local picker
      vim.ui.select = function(items, opts, on_choice)
        local wrapper = vim.ui.select
        require("lazy").load({ plugins = { "fzf-lua" } })
        if not picker then
          require("fzf-lua").register_ui_select()
          picker = vim.ui.select
          vim.ui.select = wrapper
        end
        -- Answer after the picker window has closed. Otherwise its Enter key also
        -- accepts the next input() prompt, such as the debugger's program path.
        picker(items, opts, function(...)
          local choice, index = ...
          vim.defer_fn(function()
            on_choice(choice, index)
          end, 100)
        end)
      end
    end,
    keys = {
      { "<leader><leader>", fzf("files"), desc = "Files" },
      { "<leader>/", fzf("live_grep"), desc = "Grep project" },
      { "<leader>ft", fzf("grep", { search = "TODO|FIXME|XXX|HACK", no_esc = true }), desc = "TODO / FIXME markers" },
      { "<leader>ff", fzf("files"), desc = "Files" },
      { "<leader>fg", fzf("live_grep"), desc = "Grep project" },
      { "<leader>fG", fzf("live_grep", { hidden = true, no_ignore = true }), desc = "Grep everything" },
      { "<leader>fw", fzf("grep_cword"), desc = "Grep word" },
      { "<leader>fv", fzf("grep_visual"), mode = "x", desc = "Grep selection" },
      { "<leader>f/", fzf("blines"), desc = "Lines in buffer" },
      { "<leader>fb", fzf("buffers"), desc = "Buffers" },
      { "<leader>fo", fzf("oldfiles"), desc = "Recent files" },
      { "<leader>f.", fzf("resume"), desc = "Resume last picker" },
      { "<leader>fs", fzf("lsp_document_symbols"), desc = "Document symbols" },
      { "<leader>fS", fzf("lsp_live_workspace_symbols"), desc = "Workspace symbols" },
      { "<leader>fr", fzf("lsp_references"), desc = "References" },
      { "<leader>fd", fzf("diagnostics_document"), desc = "Buffer diagnostics" },
      { "<leader>fD", fzf("diagnostics_workspace"), desc = "Workspace diagnostics" },
      { "<leader>fm", fzf("marks"), desc = "Marks" },
      { "<leader>fh", fzf("helptags"), desc = "Help" },
      { "<leader>fk", fzf("keymaps"), desc = "Keymaps" },
      { "<leader>fc", fzf("commands"), desc = "Command palette" },
    },
    opts = {
      defaults = { file_icons = require("amir.user").icons, git_icons = false },
      winopts = { height = 0.85, width = 0.9, preview = { layout = "flex", horizontal = "right:55%" } },
    },
  },
  {
    "stevearc/oil.nvim",
    lazy = false, -- so `nvim some/dir` opens in oil
    keys = { { "-", "<cmd>Oil<cr>", desc = "Parent directory" } },
    opts = {
      columns = { "permissions", "size" },
      view_options = { show_hidden = true },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/pro.lua" <<'AMIR_EOF'
local trusted = not vim.g.untrusted

return {
  {
    "folke/trouble.nvim", -- one panel for diagnostics, references and lists
    cmd = "Trouble",
    opts = {},
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Problems in this file" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle<cr>", desc = "Problems in workspace" },
      { "<leader>xr", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "Definitions / references panel" },
      { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols panel" },
    },
  },
  {
    "stevearc/quicker.nvim", -- the quickfix list becomes editable
    ft = "qf",
    opts = {},
  },
  {
    "MagicDuck/grug-far.nvim", -- project-wide search and replace with preview
    cmd = "GrugFar",
    keys = {
      { "<leader>sr", "<cmd>GrugFar<cr>", desc = "Search and replace" },
      {
        "<leader>sw",
        function()
          require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
        end,
        desc = "Replace word under cursor",
      },
      {
        "<leader>sr",
        function()
          require("grug-far").with_visual_selection()
        end,
        mode = "x",
        desc = "Replace selection",
      },
    },
    opts = {},
  },
  {
    "nvim-neotest/neotest", -- run and debug single tests, results in the gutter
    cond = trusted,
    dependencies = { "nvim-neotest/nvim-nio", "nvim-neotest/neotest-python" },
    config = function()
      require("neotest").setup({
        adapters = {
          require("rustaceanvim.neotest"),
          require("neotest-python")({ python = require("amir.util").project_python }),
        },
      })
    end,
    keys = {
      {
        "<leader>Tn",
        function()
          require("neotest").run.run()
        end,
        desc = "Nearest test",
      },
      {
        "<leader>Tf",
        function()
          require("neotest").run.run(vim.fn.expand("%"))
        end,
        desc = "Tests in file",
      },
      {
        "<leader>Ta",
        function()
          require("neotest").run.run(vim.uv.cwd())
        end,
        desc = "All tests",
      },
      {
        "<leader>Td",
        function()
          require("neotest").run.run({ strategy = "dap" })
        end,
        desc = "Debug nearest test",
      },
      {
        "<leader>Tl",
        function()
          require("neotest").run.run_last()
        end,
        desc = "Run last",
      },
      {
        "<leader>Ts",
        function()
          require("neotest").summary.toggle()
        end,
        desc = "Test summary",
      },
      {
        "<leader>To",
        function()
          require("neotest").output.open({ enter = true })
        end,
        desc = "Test output",
      },
      {
        "<leader>Tx",
        function()
          require("neotest").run.stop()
        end,
        desc = "Stop",
      },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/rust.lua" <<'AMIR_EOF'
local trusted = not vim.g.untrusted

return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    cond = trusted,
    lazy = false, -- already lazy by filetype internally
    init = function()
      vim.g.rustaceanvim = {
        server = {
          on_attach = function(_, buf)
            vim.lsp.inlay_hint.enable(true, { bufnr = buf }) -- types inline; <leader>uh toggles
          end,
          default_settings = {
            ["rust-analyzer"] = {
              check = { command = vim.fn.executable("cargo-clippy") == 1 and "clippy" or "check" },
              procMacro = { enable = true },
            },
          },
        },
        dap = {
          -- CodeLLDB shows Rust types best; plain lldb-dap is the fallback.
          adapter = function()
            local util = require("amir.util")
            local codelldb = util.first_exe({ "codelldb" })
            if codelldb then
              return {
                type = "server",
                port = "${port}",
                executable = { command = codelldb, args = { "--port", "${port}" } },
              }
            end
            local lldb = util.lldb_dap()
            return lldb and { type = "executable", command = lldb, name = "lldb" } or false
          end,
        },
      }
      -- TOML checking and completion for Cargo.toml and friends.
      if trusted and vim.fn.executable("taplo") == 1 then
        vim.lsp.enable("taplo")
      end
    end,
  },
  {
    "saecki/crates.nvim", -- crate versions, features and updates inside Cargo.toml
    cond = trusted,
    event = "BufRead Cargo.toml",
    opts = {
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/tasks.lua" <<'AMIR_EOF'
return {
  {
    "stevearc/overseer.nvim",
    cond = not vim.g.untrusted,
    cmd = { "OverseerRun", "OverseerToggle", "OverseerShell", "OverseerTaskAction" },
    keys = {
      { "<leader>rr", "<cmd>OverseerRun<cr>", desc = "Run task" },
      { "<leader>rt", "<cmd>OverseerToggle<cr>", desc = "Task list" },
      { "<leader>rs", "<cmd>OverseerShell<cr>", desc = "Run shell command as task" },
      { "<leader>ra", "<cmd>OverseerTaskAction<cr>", desc = "Task action" },
    },
    config = function()
      local overseer = require("overseer")
      overseer.setup()
      -- Compiler output goes to quickfix, which opens when something parses.
      overseer.add_template_hook({}, function(task, hook)
        hook.add_component(task, { "on_output_quickfix", open_on_match = true })
      end)
    end,
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/themes.lua" <<'AMIR_EOF'
-- Extra themes load only when chosen (<leader>ut). The default theme is VS Code Dark.
-- Names such as solarized-light come from the colors/ folder of this config.
return {
  { "Mofiqul/vscode.nvim", lazy = true, opts = { italic_comments = true, underline_links = true } },
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
  { "ellisonleao/gruvbox.nvim", lazy = true },
  { "EdenEast/nightfox.nvim", lazy = true },
  { "navarasu/onedark.nvim", lazy = true },
  { "sainnhe/everforest", lazy = true },
  { "sainnhe/gruvbox-material", lazy = true },
  { "olimorris/onedarkpro.nvim", lazy = true }, -- One Light
  { "maxmx03/solarized.nvim", lazy = true }, -- Solarized and Selenized, light and dark
  { "lifepillar/vim-solarized8", lazy = true }, -- the classic, colour-accurate port
  {
    "mcchrish/zenbones.nvim", -- calm, low-contrast; compat mode avoids the lush dependency
    lazy = true,
    init = function()
      vim.g.zenbones_compat = 1
      vim.g.seoulbones_compat = 1
    end,
  },
  {
    "f-person/auto-dark-mode.nvim", -- follow the macOS light / dark setting (off by default)
    cond = require("amir.user").follow_system,
    lazy = false,
    opts = {
      set_dark_mode = function()
        require("amir.themes").follow("dark")
      end,
      set_light_mode = function()
        require("amir.themes").follow("light")
      end,
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/treesitter.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/lua/amir/plugins/ui.lua" <<'AMIR_EOF'
local user = require("amir.user")

local function dashboard_keys()
  local function key(k, desc, action)
    return { key = k, desc = desc, action = action, icon = user.icons and "󰅂 " or "> " }
  end
  return {
    key("f", "Find file", ":FzfLua files"),
    key("g", "Grep project", ":FzfLua live_grep"),
    key("r", "Recent files", ":FzfLua oldfiles"),
    key("s", "Restore session", ":lua require('amir.tools.session').load()"),
    key("n", "New file", ":enew"),
    key("k", "Keymaps", ":FzfLua keymaps"),
    key("p", "Plugins", ":Lazy"),
    key("q", "Quit", ":qa"),
  }
end

return {
  {
    "folke/tokyonight.nvim",
    lazy = true, -- loaded when chosen; the startup theme is applied from init.lua
    opts = { styles = { sidebars = "dark", floats = "dark" } },
  },
  {
    "folke/snacks.nvim", -- start page, indent scope, smooth scroll, notifications, zen
    lazy = false,
    priority = 950,
    opts = {
      bigfile = { enabled = true },
      quickfile = { enabled = true },
      input = { enabled = true },
      notifier = { enabled = true, timeout = 3000 },
      statuscolumn = { enabled = true },
      words = { enabled = true },
      scroll = { enabled = user.smooth_scroll },
      indent = { enabled = true, animate = { enabled = user.animations } },
      lazygit = {},
      zen = {},
      dashboard = {
        preset = {
          header = "N E O V I M\nrust · systems · security",
          keys = dashboard_keys(),
        },
        sections = {
          { section = "header" },
          { section = "keys", gap = 1, padding = 1 },
          { section = "startup" },
        },
      },
    },
    init = function()
      -- The start page is an unlisted buffer, which gets no key menu by default.
      vim.api.nvim_create_autocmd("User", {
        pattern = "SnacksDashboardOpened",
        callback = function()
          vim.schedule(function()
            if _G.MiniClue then
              MiniClue.ensure_buf_triggers()
            end
          end)
        end,
      })
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = function()
      local function recording()
        local reg = vim.fn.reg_recording()
        return reg == "" and "" or ("recording @" .. reg)
      end
      return {
        options = {
          theme = "auto",
          globalstatus = true,
          icons_enabled = user.icons,
          section_separators = user.icons and { left = "", right = "" } or "",
          component_separators = "│",
          disabled_filetypes = { statusline = { "snacks_dashboard" } },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff" },
          lualine_c = { "diagnostics", { "filename", path = 1 } },
          lualine_x = { recording, "searchcount", "lsp_status" },
          lualine_y = { "filetype", "progress" },
          lualine_z = { "location" },
        },
      }
    end,
  },
  {
    "Bekaboo/dropbar.nvim", -- breadcrumbs: file > module > function
    opts = {
      bar = {
        -- Real files only: no breadcrumbs on terminals, sidebars or popups.
        enable = function(buf, win)
          return vim.api.nvim_buf_is_valid(buf)
            and vim.api.nvim_win_is_valid(win)
            and vim.bo[buf].buftype == ""
            and vim.api.nvim_buf_get_name(buf) ~= ""
            and vim.api.nvim_win_get_config(win).relative == ""
            and not vim.g.amir_clean
        end,
      },
    },
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      {
        "<leader>;",
        function()
          require("dropbar.api").pick()
        end,
        desc = "Pick from breadcrumbs",
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter-context", -- keeps the enclosing signature visible
    event = { "BufReadPost", "BufNewFile" },
    opts = { max_lines = 4, multiline_threshold = 1 },
    keys = {
      {
        "[x",
        function()
          require("treesitter-context").go_to_context(vim.v.count1)
        end,
        desc = "Up to context",
      },
      { "<leader>uc", "<cmd>TSContext toggle<cr>", desc = "Toggle sticky context" },
    },
  },
  {
    "HiPhish/rainbow-delimiters.nvim",
    submodules = false, -- only test fixtures, hosted elsewhere and not needed
    event = { "BufReadPost", "BufNewFile" },
    init = function()
      vim.g.rainbow_delimiters = {
        condition = function(buf)
          return vim.api.nvim_buf_line_count(buf) < 10000
        end,
      }
    end,
  },
  {
    "sphamba/smear-cursor.nvim", -- the cursor glides while you type
    cond = user.smooth_typing,
    event = "VeryLazy",
    config = function()
      -- smear-cursor draws a thin vertical bar in Insert mode and has no underline
      -- option. Load a copy of its shape rule that treats Insert like Replace mode,
      -- which draws a bar along the bottom of the cell, matching the underline cursor.
      local function underline_in_insert()
        local path = vim.api.nvim_get_runtime_file("lua/smear_cursor/animation.lua", false)[1]
        local file = path and io.open(path, "r")
        if not file then
          return false
        end
        local text = file:read("*a")
        file:close()
        local old = 'return vim.api.nvim_get_mode().mode == "R" and config.horizontal_bar_cursor_replace_mode'
        local new = 'local m = vim.api.nvim_get_mode().mode; return (m == "R" or m == "i") and config.horizontal_bar_cursor_replace_mode'
        local from, to = text:find(old, 1, true)
        if not from then
          return false
        end
        local chunk = loadstring(text:sub(1, from - 1) .. new .. text:sub(to + 1), "@" .. path)
        if not chunk then
          return false
        end
        package.loaded["smear_cursor.animation"] = chunk()
        return true
      end

      -- If a plugin update changes that code, fall back to no glide rather than a bar.
      local underline = underline_in_insert()
      local smear = require("smear_cursor")
      smear.setup({
        enabled = false,
        smear_insert_mode = underline,
        vertical_bar_cursor_insert_mode = false,
        smear_between_buffers = false,
        smear_terminal_mode = false,
        stiffness_insert_mode = 0.8,
        trailing_stiffness_insert_mode = 0.8,
        damping_insert_mode = 0.95,
      })
      -- Insert mode only: no trail across the screen on Page Up / Page Down or jumps.
      vim.api.nvim_create_autocmd("ModeChanged", {
        group = vim.api.nvim_create_augroup("amir_smear", { clear = true }),
        callback = function()
          smear.enabled = underline and vim.fn.mode():sub(1, 1) == "i"
        end,
      })
    end,
  },
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    priority = 900,
    opts = { preset = "modern" },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    opts = {},
  },
  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeFindFile" },
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "Explorer" },
      { "<leader>E", "<cmd>NvimTreeFindFile<cr>", desc = "Show this file in explorer" },
    },
    opts = {
      hijack_netrw = false, -- directories belong to oil
      hijack_directories = { enable = false },
      update_focused_file = { enable = true },
      view = { width = 30 },
      git = { enable = not vim.g.untrusted },
      filters = { dotfiles = false, git_ignored = false },
      renderer = {
        group_empty = true,
        root_folder_label = ":t",
        indent_markers = { enable = true },
        icons = {
          show = { file = user.icons, folder = user.icons, git = true },
          glyphs = {
            git = { unstaged = "M", staged = "S", unmerged = "!", renamed = "R", untracked = "?", deleted = "D", ignored = "I" },
          },
        },
      },
    },
  },
  {
    "stevearc/aerial.nvim",
    cmd = { "AerialToggle", "AerialOpen", "AerialNavToggle" },
    keys = {
      { "<leader>o", "<cmd>AerialToggle!<cr>", desc = "Outline" },
      { "<leader>O", "<cmd>AerialNavToggle<cr>", desc = "Outline navigator" },
    },
    opts = {
      backends = { "lsp", "treesitter", "markdown", "man" },
      layout = { default_direction = "right", min_width = 30, placement = "edge" },
      attach_mode = "global",
      nerd_font = user.icons,
      show_guides = true,
    },
  },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = { modes = { search = { enabled = false } } },
    keys = {
      {
        "s",
        function()
          require("flash").jump()
        end,
        mode = { "n", "x", "o" },
        desc = "Jump anywhere",
      },
      {
        "S",
        function()
          require("flash").treesitter()
        end,
        mode = { "n", "o" },
        desc = "Select syntax node",
      },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/plugins/windows.lua" <<'AMIR_EOF'
local user = require("amir.user")

local function splits(fn)
  return function()
    require("smart-splits")[fn]()
  end
end

local function barbar(cmd)
  return "<cmd>" .. cmd .. "<cr>"
end

return {
  {
    "romgrk/barbar.nvim", -- file tabs: reorder, pin, jump by letter
    event = "VeryLazy",
    init = function()
      vim.g.barbar_auto_setup = false
    end,
    config = function()
      require("barbar").setup({
        animation = user.animations,
        auto_hide = false,
        tabpages = true,
        focus_on_close = "previous",
        icons = {
          filetype = { enabled = user.icons },
          buffer_index = true,
          pinned = { button = user.icons and "󰐃" or "P", filename = true },
          button = user.icons and "󰅖" or "x",
          separator = { left = "▎", right = "" },
          modified = { button = "●" },
        },
        sidebar_filetypes = {
          NvimTree = true,
          aerial = { event = "BufWinLeave", text = "Outline" },
        },
      })
    end,
    keys = function()
      local keys = {
        { "<S-h>", barbar("BufferPrevious"), desc = "Previous file tab" },
        { "<S-l>", barbar("BufferNext"), desc = "Next file tab" },
        { "<A-,>", barbar("BufferMovePrevious"), desc = "Move tab left" },
        { "<A-.>", barbar("BufferMoveNext"), desc = "Move tab right" },
        { "<leader>bj", barbar("BufferPick"), desc = "Jump to tab by letter" },
        { "<leader>bx", barbar("BufferPickDelete"), desc = "Close tab by letter" },
        { "<leader>bp", barbar("BufferPin"), desc = "Pin tab" },
        { "<leader>bd", barbar("BufferClose"), desc = "Close tab, keep layout" },
        { "<leader>bo", barbar("BufferCloseAllButCurrentOrPinned"), desc = "Close other tabs (keep pinned)" },
        { "<leader>bh", barbar("BufferCloseBuffersLeft"), desc = "Close tabs to the left" },
        { "<leader>bl", barbar("BufferCloseBuffersRight"), desc = "Close tabs to the right" },
        { "<leader>bs", barbar("BufferOrderByDirectory"), desc = "Sort tabs by folder" },
      }
      for i = 1, 9 do
        keys[#keys + 1] = { "<A-" .. i .. ">", barbar("BufferGoto " .. i), desc = "File tab " .. i }
      end
      return keys
    end,
  },
  {
    "tiagovla/scope.nvim", -- each tab page (workspace) keeps its own file tabs
    event = "VeryLazy",
    opts = {},
  },
  {
    "mrjones2014/smart-splits.nvim", -- move, resize and swap windows (tmux aware)
    lazy = false,
    opts = {},
    keys = {
      { "<C-h>", splits("move_cursor_left"), desc = "Window left" },
      { "<C-j>", splits("move_cursor_down"), desc = "Window down" },
      { "<C-k>", splits("move_cursor_up"), desc = "Window up" },
      { "<C-l>", splits("move_cursor_right"), desc = "Window right" },
      { "<A-Left>", splits("resize_left"), desc = "Resize left" },
      { "<A-Down>", splits("resize_down"), desc = "Resize down" },
      { "<A-Up>", splits("resize_up"), desc = "Resize up" },
      { "<A-Right>", splits("resize_right"), desc = "Resize right" },
      { "<leader>wh", splits("swap_buf_left"), desc = "Swap with left window" },
      { "<leader>wj", splits("swap_buf_down"), desc = "Swap with window below" },
      { "<leader>wk", splits("swap_buf_up"), desc = "Swap with window above" },
      { "<leader>wl", splits("swap_buf_right"), desc = "Swap with right window" },
    },
  },
}
AMIR_EOF

cat > "$CFG/lua/amir/rust_keys.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/lua/amir/themes.lua" <<'AMIR_EOF'
-- Theme picker with live preview, light/dark flip, and a remembered choice.
local M = {}
local state = vim.fn.stdpath("state")

M.dark = {
  "tokyonight-night",
  "tokyonight-storm",
  "tokyonight-moon",
  "catppuccin-mocha",
  "catppuccin-macchiato",
  "catppuccin-frappe",
  "kanagawa-wave",
  "kanagawa-dragon",
  "rose-pine-main",
  "rose-pine-moon",
  "gruvbox-dark",
  "nightfox",
  "carbonfox",
  "nordfox",
  "onedark-dark",
  "everforest-dark",
  "vscode-dark",
  "solarized-dark",
  "selenized-dark",
  "solarized8-dark",
  "zenbones-dark",
  "seoulbones-dark",
  "gruvbox-material-dark",
}
M.light = {
  "solarized-light",
  "selenized-light",
  "solarized8-light",
  "tokyonight-day",
  "catppuccin-latte",
  "rose-pine-dawn",
  "kanagawa-lotus",
  "gruvbox-light",
  "dayfox",
  "dawnfox",
  "everforest-light",
  "onedark-light",
  "onelight",
  "vscode-light",
  "zenbones-light",
  "seoulbones-light",
  "gruvbox-material-light",
}

-- Counterpart for the light/dark flip.
local pairs_ = {
  ["tokyonight-night"] = "tokyonight-day",
  ["tokyonight-storm"] = "tokyonight-day",
  ["tokyonight-moon"] = "tokyonight-day",
  ["catppuccin-mocha"] = "catppuccin-latte",
  ["catppuccin-macchiato"] = "catppuccin-latte",
  ["catppuccin-frappe"] = "catppuccin-latte",
  ["kanagawa-wave"] = "kanagawa-lotus",
  ["kanagawa-dragon"] = "kanagawa-lotus",
  ["rose-pine-main"] = "rose-pine-dawn",
  ["rose-pine-moon"] = "rose-pine-dawn",
  ["gruvbox-dark"] = "gruvbox-light",
  ["nightfox"] = "dayfox",
  ["carbonfox"] = "dayfox",
  ["nordfox"] = "dawnfox",
  ["onedark-dark"] = "onedark-light",
  ["everforest-dark"] = "everforest-light",
  ["vscode-dark"] = "vscode-light",
  ["solarized-dark"] = "solarized-light",
  ["selenized-dark"] = "selenized-light",
  ["solarized8-dark"] = "solarized8-light",
  ["zenbones-dark"] = "zenbones-light",
  ["seoulbones-dark"] = "seoulbones-light",
  ["gruvbox-material-dark"] = "gruvbox-material-light",
  ["onelight"] = "onedark-dark",
}
for dark, light in pairs(vim.deepcopy(pairs_)) do
  pairs_[light] = pairs_[light] or dark
end

M.current = nil

local function read(name)
  local ok, lines = pcall(vim.fn.readfile, state .. "/" .. name)
  return ok and lines[1] or nil
end

function M.apply(name)
  if pcall(vim.cmd.colorscheme, name) then
    M.current = name
    return true
  end
  return false
end

--- Saved choice first, then lua/amir/user.lua, then a built-in theme.
function M.load()
  for _, name in ipairs({ read("theme") or "", require("amir.user").theme, "habamax" }) do
    if name ~= "" and M.apply(name) then
      return
    end
  end
end

local function remember(name)
  vim.fn.writefile({ name }, state .. "/theme")
end

local function names_to_hide(keep)
  -- fzf-lua lists every installed colour scheme; hide all that are not in `keep`.
  local all = vim.fn.getcompletion("", "color")
  local lazy = package.loaded["lazy.core.util"]
  if lazy and lazy.get_unloaded_rtp then
    for _, file in ipairs(vim.fn.globpath(table.concat(lazy.get_unloaded_rtp(""), ","), "colors/*", true, true)) do
      all[#all + 1] = vim.fn.fnamemodify(file, ":t:r")
    end
  end
  local wanted = {}
  for _, name in ipairs(keep) do
    wanted[name] = true
  end
  local patterns = {}
  for _, name in ipairs(all) do
    if not wanted[name] then
      patterns[#patterns + 1] = "^" .. vim.pesc(name) .. "$"
    end
  end
  return patterns
end

--- For auto-dark-mode: switch to the light or dark twin of the current theme.
function M.follow(mode)
  local current = M.current or require("amir.user").theme
  local is_dark = vim.tbl_contains(M.dark, current)
  if (mode == "dark") ~= is_dark then
    M.flip()
  end
end

function M.pick(which)
  local keep = which == "light" and M.light or vim.list_extend(vim.list_extend({}, M.dark), M.light)
  require("fzf-lua").colorschemes({
    ignore_patterns = names_to_hide(keep),
    winopts = { height = 0.6, width = 0.35 },
    actions = {
      ["enter"] = function(selected)
        if selected[1] and M.apply(selected[1]) then
          remember(selected[1])
          vim.notify("Theme: " .. selected[1])
        end
      end,
    },
  })
end

--- Switch between the light and dark version of the current theme family.
function M.flip()
  local current = M.current or read("theme") or require("amir.user").theme
  local other = pairs_[current]
  if not other then
    other = vim.o.background == "dark" and "solarized-light" or "tokyonight-night"
  end
  if M.apply(other) then
    remember(other)
    vim.notify("Theme: " .. other)
  end
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/binary.lua" <<'AMIR_EOF'
-- Static inspection through external tools. The target is never executed
-- (which is why `ldd` is not used here).
local M = {}
local util = require("amir.util")

local function target(arg)
  local path = (arg and arg ~= "") and arg or vim.api.nvim_buf_get_name(0)
  path = vim.fn.fnamemodify((path:gsub("^hex://", "")), ":p")
  if not vim.uv.fs_stat(path) or vim.fn.isdirectory(path) == 1 then
    path = vim.fn.input("Binary: ", vim.fn.getcwd() .. "/", "file")
  end
  return vim.uv.fs_stat(path) and path or nil
end

local function show(title, cmd, ft)
  vim.system(cmd, { text = true }, function(out)
    vim.schedule(function()
      local text = (out.stdout or "") .. (out.stderr or "")
      util.scratch(title, vim.split(text, "\n"), ft)
    end)
  end)
end

local function missing(what)
  vim.notify(what .. " is not installed", vim.log.levels.WARN)
end

function M.info(arg)
  local path = target(type(arg) == "string" and arg or nil)
  if not path then
    return
  end
  local head = assert(io.open(path, "rb"))
  local magic = head:read(4)
  head:close()
  if magic == "\127ELF" and vim.fn.executable("readelf") == 1 then
    show("readelf", { "readelf", "-W", "-h", "-l", "-S", "-d", path })
  elseif vim.fn.executable("otool") == 1 and magic ~= "\127ELF" then
    show("otool", { "otool", "-h", "-l", "-L", path })
  elseif vim.fn.executable("rabin2") == 1 then
    show("rabin2", { "rabin2", "-I", "-S", "-l", path })
  else
    missing("readelf / otool / rabin2")
  end
end

--- :Disasm [file] [symbol]
function M.disasm(path_arg, symbol)
  local path = target(type(path_arg) == "string" and path_arg or nil)
  local objdump = util.first_exe({ "objdump", "llvm-objdump" })
  if not path then
    return
  end
  if not objdump then
    return missing("objdump")
  end
  local version = vim.system({ objdump, "--version" }, { text = true }):wait().stdout or ""
  local llvm = version:find("LLVM") ~= nil
  local cmd = { objdump, "-C", "-d" }
  -- Mach-O C symbols carry a leading underscore.
  if symbol and symbol ~= "" and symbol:sub(1, 1) ~= "_" then
    local f = assert(io.open(path, "rb"))
    local magic = f:read(4)
    f:close()
    if magic == "\207\250\237\254" or magic == "\202\254\186\190" then
      symbol = "_" .. symbol
    end
  end
  if symbol and symbol ~= "" then
    cmd[#cmd] = (llvm and "--disassemble-symbols=" or "--disassemble=") .. symbol
  end
  -- Intel syntax applies to x86 only; other targets reject the option.
  local probe = vim.system({ objdump, "-f", path }, { text = true }):wait().stdout or ""
  if probe:find("x86") or probe:find("i386") then
    vim.list_extend(cmd, { "-M", "intel" })
  end
  cmd[#cmd + 1] = path
  show("disasm " .. vim.fs.basename(path), cmd, "asm")
end

function M.symbols()
  local path = target()
  if not path then
    return
  end
  if vim.fn.executable("nm") == 0 then
    return missing("nm")
  end
  show("nm", { "nm", "-C", path })
end

function M.strings()
  local path = target()
  if not path then
    return
  end
  if vim.fn.executable("strings") == 0 then
    return missing("strings")
  end
  show("strings", { "strings", "-a", "-t", "x", path })
end

function M.setup()
  vim.api.nvim_create_user_command("Disasm", function(o)
    M.disasm(o.fargs[1], o.fargs[2])
  end, { nargs = "*", complete = "file", desc = "Disassemble [file] [symbol]" })
  vim.api.nvim_create_user_command("BinInfo", function(o)
    M.info(o.args)
  end, { nargs = "?", complete = "file", desc = "ELF / Mach-O headers" })
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/hex.lua" <<'AMIR_EOF'
-- :Hex [file]   read-only hex view (xxd)
-- :Hex! [file]  writable; edit the HEX columns, :w patches the file
-- The ASCII column is ignored on write. The first write keeps <file>.orig.
local M = {}
local LIMIT = 16 * 1024 * 1024

local function write(buf, path)
  local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local out = vim.system({ "xxd", "-r" }, { stdin = text }):wait()
  if out.code ~= 0 then
    return vim.notify("xxd -r failed: " .. (out.stderr or ""), vim.log.levels.ERROR)
  end
  local data = out.stdout or ""
  local size = vim.uv.fs_stat(path).size
  if #data ~= size and vim.v.cmdbang == 0 then
    return vim.notify(("Size would change (%d -> %d bytes). Use :w! if intended."):format(size, #data), vim.log.levels.ERROR)
  end
  if not vim.uv.fs_stat(path .. ".orig") then
    assert(vim.uv.fs_copyfile(path, path .. ".orig"))
  end
  local f = assert(io.open(path, "wb"))
  f:write(data)
  f:close()
  vim.bo[buf].modified = false
  vim.notify(("Wrote %d bytes to %s"):format(#data, path))
end

function M.open(path, writable)
  path = vim.fn.fnamemodify(path ~= "" and path or vim.api.nvim_buf_get_name(0), ":p")
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" then
    return vim.notify("Not a file: " .. path, vim.log.levels.WARN)
  end
  if stat.size > LIMIT then
    return vim.notify("File exceeds 16 MiB; use a dedicated hex editor", vim.log.levels.WARN)
  end
  if vim.fn.executable("xxd") == 0 then
    return vim.notify("xxd is not installed", vim.log.levels.WARN)
  end
  local out = vim.system({ "xxd", path }, { text = true }):wait()
  if out.code ~= 0 then
    return vim.notify(out.stderr, vim.log.levels.ERROR)
  end

  local name = "hex://" .. path
  local old = vim.fn.bufnr("^" .. vim.fn.escape(name, "[]*?\\.$~^") .. "$")
  if old ~= -1 then
    if vim.bo[old].modified then
      return vim.cmd.sbuffer(old)
    end
    vim.api.nvim_buf_delete(old, { force = true })
  end
  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_name(buf, name)
  vim.bo[buf].swapfile = false
  vim.bo[buf].undolevels = -1
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(vim.trim(out.stdout), "\n"))
  vim.bo[buf].undolevels = vim.o.undolevels
  vim.bo[buf].buftype = writable and "acwrite" or "nofile"
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = writable
  vim.bo[buf].filetype = "xxd"
  if writable then
    vim.api.nvim_create_autocmd("BufWriteCmd", {
      buffer = buf,
      callback = function()
        write(buf, path)
      end,
    })
  end
  vim.api.nvim_set_current_buf(buf)
end

function M.setup()
  vim.api.nvim_create_user_command("Hex", function(o)
    M.open(o.args, o.bang)
  end, { bang = true, nargs = "?", complete = "file", desc = "Hex view (! = writable)" })
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/layout.lua" <<'AMIR_EOF'
-- IDE layout:  explorer | editor        | outline
--                       | terminal      |
local M = {}
local sidebars = { NvimTree = true, aerial = true }

local function sidebar_open()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if sidebars[vim.bo[vim.api.nvim_win_get_buf(win)].filetype] then
      return true
    end
  end
  return false
end

function M.close_sidebars()
  if package.loaded["nvim-tree"] then
    require("nvim-tree.api").tree.close()
  end
  if package.loaded["aerial"] then
    require("aerial").close_all()
  end
end

function M.ide()
  local terminal = require("amir.tools.terminal")
  if sidebar_open() or terminal.is_open() then
    M.close_sidebars()
    terminal.close()
    return
  end
  local editor = vim.api.nvim_get_current_win()
  -- Terminal first, so that the sidebars span the full height around it.
  terminal.toggle({ focus = false })
  require("nvim-tree.api").tree.toggle({ focus = false, find_file = true })
  if vim.o.columns >= 130 then
    require("aerial").open({ focus = false, direction = "right" })
  end
  vim.api.nvim_set_current_win(editor)
  vim.cmd.stopinsert()
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/look.lua" <<'AMIR_EOF'
-- Appearance switches: clean mode, transparent background, cheat sheet.
local M = {}
local state_dir = vim.fn.stdpath("state")

-- Clean mode: hide line numbers, signs, tab bar, breadcrumbs, guides and sticky
-- context so only the text and the status line remain. The layout stays.
local saved
function M.clean()
  if saved then
    for name, value in pairs(saved) do
      vim.o[name] = value
    end
    saved = nil
    vim.g.amir_clean = false
    pcall(vim.cmd, "TSContext enable")
    if _G.Snacks then
      Snacks.indent.enable()
    end
    vim.cmd("redrawstatus!")
    return
  end
  saved = {}
  for name, value in pairs({
    number = false,
    relativenumber = false,
    signcolumn = "no",
    showtabline = 0,
    list = false,
    statuscolumn = "",
    cursorline = false,
  }) do
    saved[name] = vim.o[name]
    vim.o[name] = value
  end
  vim.g.amir_clean = true
  pcall(vim.cmd, "TSContext disable")
  if _G.Snacks then
    Snacks.indent.disable()
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    vim.wo[win].winbar = ""
  end
end

-- Transparent background: the terminal's own background (and blur) shows through.
local groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "SignColumn",
  "EndOfBuffer",
  "FoldColumn",
  "NvimTreeNormal",
  "NvimTreeNormalNC",
  "NvimTreeEndOfBuffer",
  "NvimTreeWinSeparator",
  "WinSeparator",
  "AerialNormal",
}

local function clear_backgrounds()
  for _, name in ipairs(groups) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    if next(hl) then
      hl.bg, hl.ctermbg = nil, nil
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
end

local function transparent_wanted()
  local ok, lines = pcall(vim.fn.readfile, state_dir .. "/transparent")
  return ok and lines[1] == "on"
end

function M.transparent()
  local on = not transparent_wanted()
  vim.fn.writefile({ on and "on" or "off" }, state_dir .. "/transparent")
  if on then
    clear_backgrounds()
  else
    require("amir.themes").apply(require("amir.themes").current or "habamax")
  end
  vim.notify("Transparent background: " .. (on and "on" or "off"))
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("amir_look", { clear = true }),
    callback = function()
      if transparent_wanted() then
        clear_backgrounds()
      end
    end,
  })
  if transparent_wanted() then
    vim.schedule(clear_backgrounds)
  end
end

-- Cheat sheet: every key in one searchable page.
function M.keys()
  Snacks.win({
    file = vim.fn.stdpath("config") .. "/docs/keys.md",
    width = 0.7,
    height = 0.85,
    border = "rounded",
    title = " Keys ",
    title_pos = "center",
    ft = "markdown",
    bo = { modifiable = false },
    wo = { wrap = false, conceallevel = 2, number = false, relativenumber = false, signcolumn = "no" },
    keys = { q = "close", ["<Esc>"] = "close" },
  })
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/notes.lua" <<'AMIR_EOF'
-- Investigation notes live under Neovim's data directory, never inside the target
-- repository, so they cannot be committed there by accident.
local M = {}
local util = require("amir.util")

local function file()
  local root = util.project_root()
  local dir = vim.fn.stdpath("data") .. "/notes"
  vim.fn.mkdir(dir, "p")
  return ("%s/%s-%s.md"):format(dir, vim.fs.basename(root), vim.fn.sha256(root):sub(1, 8)), root
end

function M.open()
  vim.cmd.split(vim.fn.fnameescape(file()))
end

--- Append "path:line" plus the code at that point.
function M.add()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return vim.notify("Buffer has no file name", vim.log.levels.WARN)
  end
  local mode = vim.fn.mode()
  local first, last = vim.fn.line("."), vim.fn.line(".")
  if mode == "v" or mode == "V" or mode == "\22" then
    first, last = vim.fn.line("v"), vim.fn.line(".")
    if first > last then
      first, last = last, first
    end
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  end
  local path, root = file()
  local rel = vim.fs.relpath(root, name) or name
  local note = vim.fn.input("Note: ")
  local lines = { "", ("## %s:%d  %s"):format(rel, first, note), "```" .. vim.bo.filetype }
  vim.list_extend(lines, vim.api.nvim_buf_get_lines(0, first - 1, last, false))
  lines[#lines + 1] = "```"
  vim.fn.writefile(lines, path, "a")
  vim.cmd.checktime()
end

function M.scratch()
  require("amir.util").scratch("scratch", { "" }, "markdown")
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/semicolon.lua" <<'AMIR_EOF'
-- Insert mode, C / C++ / Rust: type ;; to jump to the end of the line and finish it
-- with a semicolon. Left alone: for (;;), semicolons inside strings, comment-only
-- lines, lines that already end in ; and lines that end in { , or \
local M = {}

local function node_at(row, col)
  -- The tree is stale while typing fast, so bring it up to date first.
  local parsed, parser = pcall(vim.treesitter.get_parser, 0)
  if parsed and parser then
    pcall(parser.parse, parser, true)
  end
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = 0, pos = { row, col } })
  return ok and node or nil
end

--- The enclosing node whose type name contains `word`, if any.
local function enclosing(node, word)
  while node do
    if node:type():find(word, 1, true) then
      return node
    end
    node = node:parent()
  end
end

--- True when the cursor is inside the header of a `for (...)`.
local function in_for_header(before)
  local depth = 0
  for i = #before, 1, -1 do
    local c = before:sub(i, i)
    if c == ")" then
      depth = depth + 1
    elseif c == "(" then
      if depth == 0 then
        return before:sub(1, i - 1):match("%f[%w_]for%s*$") ~= nil
      end
      depth = depth - 1
    end
  end
  return false
end

--- Column just after the code on this line, ignoring a trailing comment.
local function code_end(line, row)
  local last = #line
  while last > 0 and line:sub(last, last):match("%s") do
    last = last - 1
  end
  if last == 0 then
    return 0
  end
  local comment = enclosing(node_at(row, last - 1), "comment")
  if comment then
    local srow, scol = comment:range()
    if srow == row then
      local code = line:sub(1, scol):gsub("%s+$", "")
      return #code
    end
  end
  return last
end

--- Decide, without changing the buffer, whether ;; should act or stay literal.
function M.act()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  local before = line:sub(1, col)
  if in_for_header(before) then
    return false
  end
  local node = node_at(row - 1, math.max(col - 1, 0))
  if enclosing(node, "string") then
    return false
  end
  local comment = enclosing(node, "comment")
  if comment then
    local srow, scol = comment:range()
    local code_before = srow == row - 1 and line:sub(1, scol):match("%S")
    if not code_before then
      return false -- comment-only line, or inside a multi-line comment
    end
  end
  return true
end

function M.finish()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  -- One-line block such as `{ return a| }`: the ; goes before the closing brace.
  local before, after = line:sub(1, col), line:sub(col + 1)
  local code = before:gsub("%s+$", "")
  local brace_next = after:match("^%s*}") ~= nil
  local initializer = enclosing(node_at(row - 1, math.max(col - 1, 0)), "initializer") ~= nil
  if brace_next and code:match("{$") then
    -- `{|}` with nothing typed yet: only move to the end of the line.
    vim.api.nvim_win_set_cursor(0, { row, #line })
    return
  end
  if brace_next and not initializer and code ~= "" and not code:match("[;,\\]$") then
    vim.api.nvim_buf_set_text(0, row - 1, #code, row - 1, col, { ";" .. (after:match("^%s") and " " or "") })
    vim.api.nvim_win_set_cursor(0, { row, #vim.api.nvim_get_current_line() })
    return
  end
  local stop = code_end(line, row - 1)
  local last = line:sub(stop, stop)
  if stop > 0 and not last:match("[;{,\\]") then
    vim.api.nvim_buf_set_text(0, row - 1, stop, row - 1, stop, { ";" })
  end
  local new = vim.api.nvim_get_current_line()
  vim.api.nvim_win_set_cursor(0, { row, #new })
end

function M.attach(buf)
  if vim.b[buf].amir_semicolon or not require("amir.user").smart_semicolon then
    return
  end
  vim.b[buf].amir_semicolon = true
  vim.keymap.set("i", ";;", function()
    return M.act() and "<Cmd>lua require('amir.tools.semicolon').finish()<CR>" or ";;"
  end, { buffer = buf, expr = true, replace_keycodes = true, desc = "End the line with ;" })
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/session.lua" <<'AMIR_EOF'
local M = {}

local function file()
  local dir = vim.fn.stdpath("state") .. "/sessions"
  vim.fn.mkdir(dir, "p")
  return dir .. "/" .. vim.fn.sha256(vim.fn.getcwd()):sub(1, 16) .. ".vim"
end

function M.save()
  vim.cmd("mksession! " .. vim.fn.fnameescape(file()))
  vim.notify("Session saved")
end

function M.load()
  if not vim.uv.fs_stat(file()) then
    return vim.notify("No session for this directory")
  end
  vim.cmd("source " .. vim.fn.fnameescape(file()))
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/tools/terminal.lua" <<'AMIR_EOF'
local M = {}
local term = { buf = nil, win = nil }

local function open_split()
  vim.cmd("botright " .. math.max(8, math.floor(vim.o.lines * 0.28)) .. "split")
end

function M.is_open()
  return term.win ~= nil and vim.api.nvim_win_is_valid(term.win)
end

function M.close()
  if M.is_open() then
    vim.api.nvim_win_hide(term.win)
  end
  term.win = nil
end

--- Bottom terminal. The shell keeps running while hidden.
function M.toggle(opts)
  if M.is_open() and not (opts and opts.focus == false) then
    return M.close()
  end
  local previous = vim.api.nvim_get_current_win()
  open_split()
  if term.buf and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_win_set_buf(0, term.buf)
  else
    vim.cmd("enew")
    term.buf = vim.api.nvim_get_current_buf()
    vim.fn.jobstart({ vim.o.shell }, { term = true })
    vim.bo[term.buf].buflisted = false
  end
  term.win = vim.api.nvim_get_current_win()
  vim.wo[term.win].winfixheight = true
  vim.wo[term.win].number = false
  vim.wo[term.win].relativenumber = false
  vim.wo[term.win].signcolumn = "no"
  vim.wo[term.win].cursorline = false
  if opts and opts.focus == false then
    vim.api.nvim_set_current_win(previous)
  else
    vim.cmd("startinsert")
  end
end

--- Floating terminal for one program; closes when the program exits.
function M.float(cmd)
  if vim.fn.executable(cmd[1]) == 0 then
    return vim.notify(cmd[1] .. " is not installed", vim.log.levels.WARN)
  end
  local width, height = math.floor(vim.o.columns * 0.9), math.floor(vim.o.lines * 0.85)
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2) - 1,
    style = "minimal",
  })
  vim.fn.jobstart(cmd, {
    term = true,
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
      vim.cmd.checktime()
    end,
  })
  vim.cmd("startinsert")
end

--- Run an argument list (no shell, so no quoting problems) in a new split.
function M.run(cmd, cwd)
  if vim.fn.executable(cmd[1]) == 0 then
    return vim.notify(cmd[1] .. " is not installed", vim.log.levels.WARN)
  end
  open_split()
  vim.cmd("enew")
  vim.fn.jobstart(cmd, { term = true, cwd = cwd })
  vim.cmd("startinsert")
end

return M
AMIR_EOF

cat > "$CFG/lua/amir/trust.lua" <<'AMIR_EOF'
-- Untrusted mode, for reading code you do not trust:
--     NVIM_UNTRUSTED=1 nvim
-- Turns off everything that can execute project-controlled code: language servers
-- (build.rs, proc macros), formatters, task runners, debuggers, Git integrations,
-- local config files. It is NOT a sandbox. Hostile samples still belong in a VM.
local untrusted = vim.env.NVIM_UNTRUSTED == "1"
vim.g.untrusted = untrusted

-- Always off: modelines and local rc files let file contents change editor state.
vim.o.modeline = false
vim.o.exrc = false

if untrusted then
  vim.g.editorconfig = false
  vim.o.swapfile = false
  vim.o.undofile = false
  vim.o.shada = "" -- keep nothing from this session
  -- Do not let the built-in archive readers parse hostile archives.
  vim.g.loaded_tarPlugin = 1
  vim.g.loaded_zipPlugin = 1
  vim.api.nvim_create_autocmd("VimEnter", {
    callback = function()
      vim.notify("UNTRUSTED mode: LSP, format, tasks, DAP and Git plugins are disabled", vim.log.levels.WARN)
    end,
  })
end
AMIR_EOF

cat > "$CFG/lua/amir/user.lua" <<'AMIR_EOF'
-- Your personal switches. Change these rather than editing the other files.
return {
  icons = true, -- needs a Nerd Font selected in the terminal; false = plain text
  animations = true, -- animated tabs and scope line
  smooth_typing = true, -- the cursor glides while you type (Insert mode only)
  smart_semicolon = true, -- C, C++, Rust: ;; in Insert mode ends the line with ;
  smooth_scroll = false, -- animate Page Up / Page Down and Ctrl-d / Ctrl-u
  follow_system = false, -- true: switch light/dark when the macOS appearance changes
  theme = "vscode-dark", -- default only; <leader>ut picks and remembers another
}
AMIR_EOF

cat > "$CFG/lua/amir/util.lua" <<'AMIR_EOF'
local M = {}

--- First executable from a list of names, or nil.
function M.first_exe(names)
  for _, name in ipairs(names) do
    if vim.fn.executable(name) == 1 then
      return vim.fn.exepath(name)
    end
  end
end

--- lldb-dap has a different name or location on each platform.
function M.lldb_dap()
  local names = { "lldb-dap" }
  for v = 25, 18, -1 do
    names[#names + 1] = "lldb-dap-" .. v -- Debian / Ubuntu packages
  end
  local found = M.first_exe(names)
  if found then
    return found
  end
  local brew = "/opt/homebrew/opt/llvm/bin/lldb-dap"
  if vim.fn.executable(brew) == 1 then
    return brew
  end
  if vim.fn.has("mac") == 1 and vim.fn.executable("xcrun") == 1 then
    local out = vim.system({ "xcrun", "-f", "lldb-dap" }, { text = true }):wait()
    if out.code == 0 then
      return vim.trim(out.stdout)
    end
  end
end

--- Interpreter of the project being worked on (not the one running debugpy).
function M.project_python()
  if vim.env.VIRTUAL_ENV then
    return vim.env.VIRTUAL_ENV .. "/bin/python"
  end
  local root = vim.fs.root(0, { ".venv", "pyproject.toml", ".git" }) or vim.fn.getcwd()
  local local_python = root .. "/.venv/bin/python"
  if vim.fn.executable(local_python) == 1 then
    return local_python
  end
  return M.first_exe({ "python3", "python" }) or "python3"
end

function M.project_root()
  return vim.fs.root(0, { ".git" }) or vim.fn.getcwd()
end

function M.apple_silicon()
  local u = vim.uv.os_uname()
  return u.sysname == "Darwin" and u.machine == "arm64"
end

--- Read-only-ish output buffer in a split.
function M.scratch(name, lines, ft)
  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  pcall(vim.api.nvim_buf_set_name, buf, name .. " [" .. buf .. "]")
  vim.bo[buf].modified = false
  if ft then
    vim.bo[buf].filetype = ft
  end
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close" })
  return buf
end

return M
AMIR_EOF

cat > "$CFG/lua/overseer/template/cc_sanitize.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/lua/overseer/template/cmake.lua" <<'AMIR_EOF'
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
AMIR_EOF

cat > "$CFG/lua/overseer/template/pytest.lua" <<'AMIR_EOF'
return {
  name = "pytest: current file",
  condition = { filetype = { "python" } },
  builder = function()
    return { cmd = { require("amir.util").project_python(), "-m", "pytest", "-q", vim.fn.expand("%:p") } }
  end,
}
AMIR_EOF

echo "Installing plugins..."
nvim --headless "+Lazy! restore" +qa
echo "Installing the CodeLLDB debugger..."
nvim --headless "+MasonInstall codelldb" +qa || echo "WARNING: run :MasonInstall codelldb later"
echo
if command -v tree-sitter >/dev/null; then
  echo "Building parsers (slow in a VM)..."
  nvim --headless "+TSInstallCore" +qa
else
  echo "tree-sitter CLI missing: install it, then run :TSInstallCore"
fi
echo
echo "Done."
echo "1. Select 'JetBrainsMono Nerd Font' in your terminal (or set icons = false in lua/amir/user.lua)."
echo "2. Enable Option as Meta/Alt in your terminal."
echo "3. Open nvim and run :checkhealth amir"
