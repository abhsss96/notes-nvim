local M = {}

local config  = require("notes-nvim.config")
local core    = require("notes-nvim.core")
local picker  = require("notes-nvim.picker")

-- ─── Public API ──────────────────────────────────────────────────────────────

--- Open or create a note.
--- With no arguments, prompts for a note name scoped to the current project.
---@param name? string note filename (without extension)
function M.open_note(name)
  if name and name ~= "" then
    core.open_note(core.get_note_path(name), name)
  else
    vim.ui.input({ prompt = "Note name: " }, function(input)
      if input and input ~= "" then
        core.open_note(core.get_note_path(input), input)
      end
    end)
  end
end

--- Open today's daily note for the current project.
function M.open_today()
  core.open_today()
end

--- Open the project index note.
function M.open_project_index()
  core.open_project_index()
end

--- Fuzzy-find notes in the current project.
function M.find_project()
  picker.find_project_notes()
end

--- Fuzzy-find all notes.
function M.find_all()
  picker.find_all_notes()
end

--- Live-grep inside the current project's notes.
function M.grep_project()
  picker.grep_project_notes()
end

--- Live-grep across all notes.
function M.grep_all()
  picker.grep_all_notes()
end

--- Open the notes directory in netrw (or oil.nvim if available).
function M.browse()
  local dir = core.get_project_notes_dir()
  local ok, oil = pcall(require, "oil")
  if ok then
    oil.open(dir)
  else
    vim.cmd("Explore " .. vim.fn.fnameescape(dir))
  end
end

-- ─── Keymaps ─────────────────────────────────────────────────────────────────

local function setup_keymaps(km)
  if km == false then return end

  local map = function(lhs, fn, desc)
    if lhs then
      vim.keymap.set("n", lhs, fn, { desc = desc, silent = true })
    end
  end

  map(km.open_note,     M.open_note,           "Notes: open/create note")
  map(km.open_today,    M.open_today,          "Notes: today's daily note")
  map(km.project_index, M.open_project_index,  "Notes: project index")
  map(km.find_project,  M.find_project,         "Notes: find in project")
  map(km.find_all,      M.find_all,             "Notes: find all")
  map(km.grep_project,  M.grep_project,         "Notes: grep in project")
  map(km.grep_all,      M.grep_all,             "Notes: grep all")
  map(km.browse,        M.browse,               "Notes: browse")
end

-- ─── Setup ───────────────────────────────────────────────────────────────────

---@param opts? table
function M.setup(opts)
  config.setup(opts)
  setup_keymaps(config.options.keymaps)
end

return M
