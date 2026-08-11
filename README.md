# telescope-arglist.nvim

A [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) extension for
Neovim's [argument list](https://neovim.io/doc/user/editing.html#argument-list):

- send picker selections **to** the arglist
- browse/manage the arglist with a dedicated picker



## Requirements

- Neovim (uses `nvim_cmd` structured commands and `vim.fs`)
- nvim-telescope/telescope.nvim + plenary.nvim



## Install

**lazy.nvim**

```lua
{
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "mueallan/nvim-telescope-arglist",
  },
  config = function()
    require("telescope").setup({
      extensions = {
        arglist = {
          relative = true,   -- store names relative to cwd
          edit_first = false,
        },
      },
    })
    require("telescope").load_extension("arglist")
  end,
}
```



## Sending files to the arglist

The actions live in `telescope._extensions.arglist.actions`. Attach them
as mappings on whichever pickers you like. Requiring the module directly (rather
than `telescope.extensions.arglist.actions`) is load-order safe; it works
even before `load_extension` has run.

```lua
local arglist = require("telescope._extensions.arglist.actions")

require("telescope").setup({
  defaults = {
    mappings = {
      i = {
        ["<C-a>"] = arglist.add,
        ["<M-a>"] = arglist.send({ mode = "replace", edit_first = true }),
      },
      n = {
        ["ga"] = arglist.add,
        ["gA"] = arglist.replace,
      },
    },
  },
})
```

Per-picker instead of global:

```lua
require("telescope.builtin").find_files({
  attach_mappings = function(_, map)
    map({ "i", "n" }, "<C-a>", arglist.add)
    return true -- keep default mappings
  end,
})
```

Multi-selection is honored; with no multi-selection the entry under the cursor is
used. Directories are skipped and paths de-duplicated.


### Action options

`arglist.send(opts)` returns an action. `arglist.add` / `arglist.replace` are
pre-built wrappers. Per-call `opts` layer over the `setup` defaults.

| option        | default | meaning                                             |
| ------------- | ------- | --------------------------------------------------- |
| `mode`        | `"add"` | `"add"` appends; `"replace"` clears the list first  |
| `relative`    | `true`  | store names relative to cwd instead of absolute     |
| `edit_first`  | `false` | `:argument` to the first added file afterwards      |
| `local_list`  | `false` | `:arglocal` first, making the arglist window-local  |
| `keep_open`   | `false` | leave the picker open after sending                 |



## Managing the arglist

```
:Telescope arglist          " open the manager (alias of `list`)
:Telescope arglist list
```

In the manager picker:

- `<CR>` - `:argument` to the entry (jump to it)
- `<C-d>` - delete the selected / multi-selected entries (configurable via
  `delete_mapping`)

The `▸` marker shows the current arglist entry.

