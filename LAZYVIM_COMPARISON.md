# AstroNvim: duplicate keymaps and LazyVim features that are missing

As of 2026-12-24, from a runtime dump of both configs (`~/.config/nvim-astro-cl` and the LazyVim config
`~/.config/nvim`). It covers keymaps in normal, visual, select, insert, terminal, operator-pending and command-line mode, global and
buffer-local in a Python file, plus `:checkhealth which-key`, user commands and installed plugins.

**Fixed on 2026-12-25** (in both configs unless noted; marked ✅ below):
- Removed aliases: `<leader>rT`, `<leader>ru`, `<leader>rxc`, `<leader>rxu`, `<leader>roh`, `<leader>rot`,
  `<leader>b.`, `<leader>tl`.
- `<F7>` toggles the terminal in normal, insert and terminal mode (bottom terminal, = LazyVim's `<C-/>`);
  debugger stop stays on `<S-F5>`. AstroNvim also gets LazyVim's `<C-/>` (bottom) and `<M-;>` (right);
  `<C-'>` is removed.
- `]]` / `[[` jump to references in every filetype with an LSP (also Python); LazyVim already did this.
- Visual `<C-c>` yanks at once: org.nvim's visual `<C-c>c` / `<C-c>l` are removed (`<leader>oc` / `<leader>ols`
  still capture / store a link for a selection).
- AstroNvim got flash.nvim, refactoring.nvim, nvim-treesitter-context and mini.ai, set up like in LazyVim.
  AstroNvim's "Rename file" moved from `<leader>R` to `<leader>Rn`, "Toggle tabline" from `<leader>ut` to
  `<leader>uT`.

## 1. Duplicate keymaps

### 1.1 which-key duplicates (same key registered twice)

| Key | Mode | What |
|---|---|---|
| `<leader>l` | n, v | Group label "Language Tools" registered once globally and once per buffer by AstroNvim's own LSP setup (astrolsp). Only the label is doubled, no key action. Harmless; it can't be removed without overriding AstroNvim internals. |

There are no other duplicates.

### 1.2 Same action on several keys

These are intentional aliases (AstroNvim default plus your key, or old and new key). They cost nothing but take
up keys.

| Action | Keys | Mode |
|---|---|---|
| Lazygit | `<leader>gg` (✅ `<leader>tl` removed) | n |
| Neogit | `<leader>gG`, `<S-Tab>` | n |
| Toggle Oil | `<C-Tab>`, `<M-BS>`, `<leader>O` | n |
| Spell suggestions | `<leader>fs`, `z=`, `=z` | n |
| Buffer list | `<leader>bf` (✅ `<leader>b.` removed) | n |
| Next buffer | `]b`, `L`, `<C-PageDown>` | n |
| Previous buffer | `[b`, `H`, `<C-PageUp>`, `<leader>bp` | n |
| Next / previous position (jump list) | `<M-Right>` / `<M-Left>` (and Vim's `<C-i>` / `<C-o>`) | n |
| Next reference | `]]`, `]r` (✅ also in Python) | n |
| Vertical split | `\|`, `<leader>uv` | n |
| Command-line window | `c:`, `<leader>:` | n |
| Line diagnostics (hover) | `gl`, `<leader>ld` | n |
| Signature help | `gK`, `<leader>lh` | n |
| Comment line / selection | `gcc` / `gc`, `<leader>/` | n / x |
| Toggle AI CLI (sidekick) | `<leader>a<CR>`, `<leader>aA` | n |
| Bold word / selection | `zb`, `sb` | n, x |
| Remove trailing spaces | `<leader>zw`, `<leader>uW` | n |
| org: agenda / capture / store link | `<leader>oa` / `<leader>oc` / `<leader>ols` and `<C-c>a` / `<C-c>c` / `<C-c>l` (org.nvim defaults) | n (✅ `<C-c>c` / `<C-c>l` no longer in visual mode) |
| Iron: start / toggle REPL | `<leader>rR`, `<leader>tp` (✅ `<leader>rT` removed) | n |
| Iron: send line / selection | `<leader>rl`, `<leader>rs` | n, x |
| Iron: send until cursor | `<leader>rC` (✅ `<leader>ru`, `<leader>rxc`, `<leader>rxu` removed) | n |
| R: data frame head / tail | `<leader>rh` / `<leader>rt` (✅ `<leader>roh` / `<leader>rot` removed) | n, x |
| Toggle terminal | `<F7>`, `<C-/>` (✅ `<C-'>` removed; `<F7>` also in normal mode) | n, i, t |
| Terminal normal mode | `<Esc>`, `<C-BS>`, `<C-n>`, `jj` | t |
| Leave insert mode | `jj`, `jk` | i |
| Show diagnostics under the cursor | `<C-w>d`, `<C-w><C-d>` (Neovim built-in) | n |
| Debugger stop / restart / step out | `<S-F5>`, `<F17>` (✅ not `<F7>` any more) / `<C-F5>`, `<F29>` / `<F12>`, `<F23>` (`<F17>`, `<F29>`, `<F23>` are how some terminals send Shift-/Ctrl-F keys) | n |

Same label, different action (not a real duplicate, but confusing in which-key): "Type" on `<leader>At`
(neogen annotation) and `<leader>roT` (R object type).

### 1.3 Same key, different action (one wins)

| Key | Mode | Conflict |
|---|---|---|
| `<F7>` | n | ✅ Fixed: toggles the terminal in every mode (debugger stop: `<S-F5>`). |
| `]]` / `[[` | n | ✅ Fixed: buffer-local reference keys on LSP attach win over the Python ftplugin's "next/previous class or function". |
| `[a` `]a` `[A` `]A` | n | Neovim's global arglist keys (`:previous`, `:next`, `:rewind`, `:last`) are shadowed in buffers with a treesitter parser by "argument start/end" (AstroNvim). |
| `a?` / `i?` | o, x | Neovim's generic "around/inside ?" text object is shadowed by "conditional" (treesitter) in such buffers. |

### 1.4 Overlaps (a key is the prefix of longer keys, so it waits `timeoutlen` = 300 ms)

| Key | Mode | Longer keys |
|---|---|---|
| `<C-c>` (Yank) | x | ✅ Fixed: org's visual `<C-c>c` / `<C-c>l` removed, so it yanks at once. |
| `j` | i | `jj`, `jk` (leave insert mode): a typed `j` appears after a short delay. |
| `q` (delete buffer) | n | `q:` (command-line window). |
| `gc` | n | `gcc`, `gco`, `gcO` (Neovim's comment keys; normal). |

## 2. LazyVim features that AstroNvim doesn't have

Only real features. Keys that exist in AstroNvim under another name (e.g. LazyVim `<leader>cr` rename =
AstroNvim `<leader>lr`, LazyVim `<leader>sk` keymaps = `<leader>fk`, sessions = resession) are left out.

### 2.1 Plugins without an AstroNvim counterpart

| Feature (LazyVim plugin) | LazyVim keys | Notes |
|---|---|---|
| ✅ **Jump anywhere on screen** (flash.nvim) | `gs` jump, `gS` treesitter select, visual `R` treesitter search; enhanced `f`/`t`/`;` | Added (without `<C-Space>`, which toggles checkboxes in AstroNvim). |
| ✅ **Refactoring** (refactoring.nvim) | `<leader>R…`: extract function (also to file) / variable, inline variable, debug print, select refactor | Added; Rename file moved to `<leader>Rn`. |
| ✅ **Sticky scope header** (nvim-treesitter-context) | `<leader>ut` toggle | Added; Toggle tabline moved to `<leader>uT`. |
| **Message / cmdline UI** (noice.nvim) | `<leader>sn…` (history, last message, all, dismiss) | AstroNvim: nvim-notify, `<leader>fn` notifications only. |
| ✅ **Extra text objects** (mini.ai) | `q` quotes, `b` brackets, `g` whole buffer, `u` function call, `d` digits, `e` CamelCase part, `t` tag; `an`/`in` next, `al`/`il` last; `g[`/`g]` move to edge | Added; AstroNvim's treesitter ones (`aa`, `ac`, `af`, `ak`, `a?`, `ao`) still win for their keys. |
| **Surround: highlight / find** (mini.surround) | `sh`, `sf`, `sF` | vim-sandwich in AstroNvim covers add/delete/replace only. |
| **AI chat in a buffer** (codecompanion.nvim) | `<leader>C…`, `<C-,>` | Installed in AstroNvim but `enabled = false`. |
| **REST client** (kulala.nvim) | `<leader>R…` in `.http` files | |
| **Databases** (vim-dadbod, dadbod-ui, dadbod-completion) | `<leader>Du` DB UI; SQL completion from the database | AstroNvim: only the sqls LSP. |
| **LaTeX** (vimtex) | `,l…` compile, view, TOC | |
| **CMake** (cmake-tools.nvim) | `:CMake…` commands | |
| **Debug Python tests** (nvim-dap-python) | `<leader>dPt` debug method, `<leader>dPc` debug class | AstroNvim can debug Python (mason-nvim-dap) but not a single test. |
| **Debug Neovim Lua** (one-small-step-for-vimkind) | via `<leader>d…` | |
| **R tests** (neotest-testthat) | `<leader>T…` in R files | AstroNvim neotest: Python and Scala only. |
| **Project LSP settings** (neoconf.nvim) | `.neoconf.json` | AstroNvim has codesettings.nvim (VS Code settings), similar. |
| **Comment strings for embedded languages** (ts-comments.nvim) | `gc` in e.g. Vue, Markdown code blocks | Minor. |

### 2.2 Smaller features (keys or snacks functions not mapped in AstroNvim)

| Area | LazyVim |
|---|---|
| Buffers | `<leader>bp` pin / `<leader>bP` delete non-pinned, `<leader>bi` delete invisible buffers, `<leader>bD` delete buffer and window, `<leader>bs`/`bS` scratch buffers, `<leader>bO` sort with a picker (AstroNvim: `<leader>bs…` sort keys) |
| Windows / tabs | `<leader>w…` window group, `<leader>wm` / `<leader>uZ` zoom, `<leader>-` / `<leader>\|` splits, `<leader><Tab>…` tab keys |
| Pickers | autocmds `<leader>sa`, icons `<leader>si`, jumps `<leader>sj`, highlights `<leader>sH`, search history `<leader>s/`, grep open buffers `<leader>sB`, plugin spec `<leader>sp`, buffers of all tabs `<leader>fB` |
| Git | `<leader>gd` diff hunks picker, `<leader>gD` diff against origin, `<leader>gL` log (cwd), `<leader>ge` git explorer (neo-tree), `<leader>gY` copy git URL, `<leader>gb` blame line |
| LSP | `gai` / `gao` incoming / outgoing calls, `<leader>co` organize imports, `<leader>cF` format injected languages, `<leader>cS` LSP references/definitions in Trouble |
| UI toggles | `<leader>uD` dimming, `<leader>uS` smooth scroll, `<leader>ua` animations, `<leader>ui` / `<leader>uI` inspect position / treesitter tree, `<leader>uN` sidekick NES |
| Profiling | `<leader>dpp` profiler, `<leader>dph` highlights, `<leader>dps` scratch buffer (snacks profiler) |
| Treesitter | `<C-Space>` incremental selection (AstroNvim uses `<C-Space>` for checkboxes) |
| Terminal | ✅ `<C-/>` / `<F7>` bottom terminal, `<M-;>` right-hand terminal (added) |
| Misc | `<Esc>` also clears search highlighting, `<leader>K` keywordprg, `<leader>ur` redraw / clear highlighting / update diffs, `<C-f>` / `<C-b>` scroll the completion docs |

Not worth porting: `<leader>L` (LazyVim changelog) and the LazyVim extras system.

## 3. Features AstroNvim has and LazyVim doesn't (for completeness)

guess-indent (detect indentation), nvim-highlight-colors (colour previews, `<leader>uz`), render-markdown,
glow, markmap (markdown rendering / mind maps), nvim-bqf, nvim-window-picker, better-escape, aerial (LazyVim:
outline.nvim), venv-selector, clangd_extensions, nvim-vtsls, Nextflow syntax, URL highlighting (`<leader>uu`),
per-buffer syntax / semantic tokens toggles (`<leader>uy` / `<leader>uY`), virtual lines toggle (`<leader>uV`),
multicursors (`<C-BS>` clear).
