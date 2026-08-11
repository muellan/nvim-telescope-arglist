local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")
local entry_display = require("telescope.pickers.entry_display")
local config = require("telescope._extensions.arglist.config")

local M = {}

local displayer = entry_display.create({
  separator = " ",
  items = {
    { width = 1 }, -- current-entry marker
    { width = 3 }, -- 1-based index
    { remaining = true }, -- name
  },
})

local function make_display(entry)
  return displayer({
    entry.current and "▸" or " ",
    { tostring(entry.index), "TelescopeResultsNumber" },
    entry.name,
  })
end

---A fresh finder over the current arglist. Rebuilt on every refresh so the
---list reflects deletions immediately.
local function arglist_finder()
  local argv = vim.fn.argv() --[[@as string[] ]]
  local cur = vim.fn.argidx() + 1 -- argidx() is 0-based; -1 when empty
  local results = {}
  for i, name in ipairs(argv) do
    results[i] = { index = i, name = name, current = i == cur }
  end

  return finders.new_table({
    results = results,
    entry_maker = function(item)
      local abs = vim.fn.fnamemodify(item.name, ":p")
      return {
        value = item.name,
        index = item.index,
        current = item.current,
        name = vim.fn.fnamemodify(item.name, ":."),
        ordinal = item.name,
        path = abs,
        display = make_display,
      }
    end,
  })
end

---Delete the selected (or multi-selected) entries, highest index first so the
---lower indices stay valid, then refresh the finder in place.
local function delete_selection(prompt_bufnr)
  local picker = action_state.get_current_picker(prompt_bufnr)
  local selection = picker:get_multi_selection()
  if vim.tbl_isempty(selection) then
    local entry = action_state.get_selected_entry()
    selection = entry and { entry } or {}
  end

  local indices = {}
  for _, entry in ipairs(selection) do
    indices[#indices + 1] = entry.index
  end
  table.sort(indices, function(a, b)
    return a > b
  end)

  for _, i in ipairs(indices) do
    pcall(vim.cmd, { cmd = "argdelete", range = { i } })
  end

  picker:refresh(arglist_finder(), { reset_prompt = false })
end

---:Telescope arglist  /  :Telescope arglist list
---@param opts? table telescope picker opts
function M.list(opts)
  opts = opts or {}

  if vim.fn.argc() == 0 then
    vim.notify("arglist: empty", vim.log.levels.INFO)
    return
  end

  pickers
    .new(opts, {
      prompt_title = "Arglist",
      finder = arglist_finder(),
      sorter = conf.generic_sorter(opts),
      previewer = conf.file_previewer(opts),
      attach_mappings = function(_, map)
        actions.select_default:replace(function(prompt_bufnr)
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then
            vim.cmd({ cmd = "argument", range = { entry.index } })
          end
        end)

        map({ "i", "n" }, config.options.delete_mapping, delete_selection)
        return true
      end,
    })
    :find()
end

return M
