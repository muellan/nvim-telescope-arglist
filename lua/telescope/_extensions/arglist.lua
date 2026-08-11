local ok, telescope = pcall(require, "telescope")
if not ok then
  error("telescope-arglist.nvim requires nvim-telescope/telescope.nvim")
end

local config = require("telescope._extensions.arglist.config")
local ext_actions = require("telescope._extensions.arglist.actions")
local picker = require("telescope._extensions.arglist.picker")

return telescope.register_extension({
  setup = function(ext_config, _)
    config.setup(ext_config)
  end,
  exports = {
    -- `:Telescope arglist` (default) and `:Telescope arglist list`
    arglist = picker.list,
    list = picker.list,
    -- Namespace for user mappings on other pickers.
    -- Prefer requiring the module directly in mappings (load-order safe):
    --   require("telescope._extensions.arglist.actions")
    actions = ext_actions,
  },
})
