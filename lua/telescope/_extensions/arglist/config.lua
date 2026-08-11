local M = {}

---@class ArglistOpts
---@field mode? "add"|"replace"  append to the arglist (default) or clear it first
---@field relative? boolean      store names relative to cwd (default true)
---@field edit_first? boolean    :argument to the first added file afterwards
---@field local_list? boolean    make the window's arglist local (:arglocal) first
---@field keep_open? boolean     do not close the picker
---@field delete_mapping? string key in the manager picker that deletes entries

---Defaults for the send actions. Merged under any per-call opts.
---@type ArglistOpts
M.defaults = {
  mode = "add",
  relative = true,
  edit_first = false,
  local_list = false,
  keep_open = false,
  delete_mapping = "<C-d>",
}

---Live options, overwritten by `telescope.setup { extensions = { arglist = {...} } }`.
---@type ArglistOpts
M.options = vim.deepcopy(M.defaults)

---@param ext_config? ArglistOpts
function M.setup(ext_config)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), ext_config or {})
end

return M
