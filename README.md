# AstroNvim User Configuration

My personal AstroNvim user configuration for [AstroNvim v7](https://github.com/AstroNvim/AstroNvim)

This AstroNvimUser configuration builds on the user configuraion of [Micah Halter](https://code.mehalter.com/AstroNvim_user/~files/master)

## Installation

```zsh
git clone https://github.com/kraxli/AstroNvimUser.git ~/.config/nvim
```

Initialize AstroVim

```zsh
nvim  --headless -c 'quitall'
```

## Adding user settings

```zsh
git clone https://github.com/<git_user>/<your_local_nvim_repo.git>  ~/.config/nvim/lua/user
```

## Notes on this repo

My own plugin specs and the _extensions_ of Micah's plugin specs live in `lua/plugins/kraxli/` (formerly the files with the suffix `X`); Micah's files are not modified.
I separate own files and configurations as good as possible, to ease updating and merging.

Layout:

- `lua/plugins/*.lua`: Micah's plugin specs, unchanged (easy merging from upstream).
- `lua/plugins/kraxli/*.lua`: my plugin specs and overrides, imported after Micah's (`lua/lazy_setup.lua`), so their opts merge on top.
  - `astrocore.lua`: options, globals, filetypes; `mappings.lua`: plugin-free keymaps; `autocmds.lua`: plugin-free autocmds.
  - Keymaps / autocmds that call a plugin live in that plugin's file.
- `lua/kraxli/`: my helper modules (`utils`, `commands`, `confirm_popup`, `iron`, `term`, `notes`, `links`, `whichkey`, `os`, `text`).
- `lua/user/settings.lua`: personal globals (`dirPkd`, …), loaded first from `init.lua`.
- OS checks only via `require("kraxli.os")` (`is_win` / `is_unix` / `is_mac`): a bare `vim.fn.has(...)` returns 0/1 and 0 is truthy in Lua.

## Org files: deleting a task

Put the cursor on the task's heading line (or anywhere inside the task), then:

| Key | Deletes | Use when |
|---|---|---|
| `dar` | the task with its text **and all its sub-tasks** | the normal way |
| `dah` | only the task's own heading and text; sub-tasks stay | you want to keep the sub-tasks |
| `<leader>ohd` | the same as `dar`; paste it elsewhere with `<leader>ohp` | moving a task by hand |

`dar` and `dah` are ordinary Vim deletes: `u` undoes them, `p` pastes the task again.

To keep a record instead of deleting:

- `<leader>o$` moves the task to the archive file.
- `<leader>ohA` adds the `ARCHIVE` tag: the task stays folded and is left out of searches.
