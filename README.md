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
