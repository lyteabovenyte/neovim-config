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
