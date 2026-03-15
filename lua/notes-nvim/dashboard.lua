local M = {}

--- Return the N most recently modified note files across all projects.
---@param notes_dir string expanded path to the root notes directory
---@param limit integer max number of files to return
---@return string[] list of absolute file paths, newest first
local function recent_notes(notes_dir, limit)
  local ext     = require("notes-nvim.config").options.note_extension
  local pattern = notes_dir .. "/**/*" .. ext
  local files   = vim.fn.glob(pattern, false, true)
  local shallow = vim.fn.glob(notes_dir .. "/*" .. ext, false, true)

  local seen, all = {}, {}
  for _, f in ipairs(vim.list_extend(shallow, files)) do
    if not seen[f] and vim.fn.filereadable(f) == 1 then
      seen[f] = true
      all[#all + 1] = { path = f, mtime = vim.fn.getftime(f) }
    end
  end

  table.sort(all, function(a, b) return a.mtime > b.mtime end)

  local result = {}
  for i = 1, math.min(limit, #all) do
    result[#result + 1] = all[i].path
  end
  return result
end

--- Build a snacks.nvim dashboard section showing the N most recent notes.
---
--- Usage in your snacks config:
---   sections = {
---     require("notes-nvim.dashboard").snacks_section(),
---   }
---
---@param opts? { limit?: integer, title?: string }
---@return table snacks dashboard section definition
function M.snacks_section(opts)
  opts = opts or {}
  local limit = opts.limit or 5
  local title = opts.title or "Recent Notes"

  return {
    title  = title,
    -- snacks calls `section()` lazily each time the dashboard renders
    section = function()
      local config    = require("notes-nvim.config")
      if not config.options or not config.options.notes_dir then return {} end
      local notes_dir = config.options.notes_dir

      local files = recent_notes(notes_dir, limit)
      if #files == 0 then
        return { { text = "  No notes yet", hl = "Comment" } }
      end

      local items = {}
      for i, f in ipairs(files) do
        local rel   = vim.fn.fnamemodify(f, ":~")
        local fname = vim.fn.fnamemodify(f, ":t:r")
        -- show parent folder (project name) + stem
        local project = vim.fn.fnamemodify(vim.fn.fnamemodify(f, ":h"), ":t")
        local label   = project .. "/" .. fname

        items[#items + 1] = {
          icon   = " ",
          key    = tostring(i),
          desc   = label,
          file   = f,
          action = function() vim.cmd("edit " .. vim.fn.fnameescape(f)) end,
          -- tooltip shows full path on hover
          footer = rel,
        }
      end
      return items
    end,
  }
end

return M
