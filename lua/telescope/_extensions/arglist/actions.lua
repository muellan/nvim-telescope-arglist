local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")
local from_entry = require("telescope.from_entry")
local config = require("telescope._extensions.arglist.config")

local M = {}

-- Keep '%', '#', '*', '?', '|' and friends literal so odd file names survive
-- without an fnameescape() dance. nvim_cmd applies this per-arg.
local NOMAGIC = { file = false, bar = false }

---Collect the multi-selection, falling back to the entry under the cursor.
---@param prompt_bufnr integer
---@return table[]
local function selected_entries(prompt_bufnr)
  local picker = action_state.get_current_picker(prompt_bufnr)
  local entries = picker and picker:get_multi_selection() or {}
  if vim.tbl_isempty(entries) then
    local entry = action_state.get_selected_entry()
    entries = entry and { entry } or {}
  end
  return entries
end

---Normalize entries to a de-duplicated list of file names.
---@param entries table[]
---@param relative boolean
---@return string[]
local function to_paths(entries, relative)
  local paths, seen = {}, {}
  for _, entry in ipairs(entries) do
    -- validate = false, escape = false -> raw path, we never go through a shell
    local path = from_entry.path(entry, false, false)
    if type(path) == "string" and path ~= "" then
      local abs = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
      if not seen[abs] and vim.fn.isdirectory(abs) == 0 then
        seen[abs] = true
        paths[#paths + 1] = relative and vim.fn.fnamemodify(abs, ":.") or abs
      end
    end
  end
  return paths
end

---Build a Telescope action. Per-call `opts` layer over the configured defaults,
---resolved at invocation time so `setup()` after module load is still respected.
---@param opts? ArglistOpts
---@return fun(prompt_bufnr: integer)
function M.send(opts)
  local overrides = opts or {}

  return function(prompt_bufnr)
    local o = vim.tbl_extend("keep", overrides, config.options)

    local files = to_paths(selected_entries(prompt_bufnr), o.relative)
    if vim.tbl_isempty(files) then
      vim.notify("arglist: nothing to add", vim.log.levels.WARN)
      return
    end

    if not o.keep_open then
      actions.close(prompt_bufnr)
    end

    local ok, err = pcall(function()
      if o.local_list and vim.fn.arglistid() == 0 then
        vim.cmd({ cmd = "arglocal" })
      end

      if o.mode == "replace" and vim.fn.argc() > 0 then
        vim.cmd({ cmd = "argdelete", args = { "*" }, magic = NOMAGIC })
      end

      -- :argadd is EX_RANGE|EX_ZEROR with ADDR_ARGUMENTS and has no EX_COUNT,
      -- so the "$" in ":$argadd" is a range address. Passing `count` here makes
      -- nvim_cmd reject the call outright.
      local cmd = { cmd = "argadd", args = files, magic = NOMAGIC }
      local argc = vim.fn.argc()
      if argc > 0 then
        cmd.range = { argc } -- ":$argadd" -> append instead of inserting after the current entry
      end
      vim.cmd(cmd)

      if o.edit_first then
        for i, name in ipairs(vim.fn.argv()) do
          if name == files[1] then
            vim.cmd({ cmd = "argument", range = { i } })
            break
          end
        end
      end
    end)

    -- Deferred: a notification fired in the same tick as the picker teardown can
    -- be wiped by the redraw (especially with cmdheight=0 or a notify frontend).
    if not ok then
      vim.schedule(function()
        vim.notify("arglist: " .. tostring(err), vim.log.levels.ERROR)
      end)
      return
    end

    local total = vim.fn.argc()
    vim.schedule(function()
      vim.notify(("arglist: +%d file%s (%d total)"):format(#files, #files == 1 and "" or "s", total))
    end)
  end
end

---Convenience actions, usable directly as mappings.
M.add = M.send()
M.replace = M.send({ mode = "replace" })

return M
