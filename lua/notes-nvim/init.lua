local M = {}

M.version = "1.0.0"

local config  = require("notes-nvim.config")
local core    = require("notes-nvim.core")
local picker  = require("notes-nvim.picker")
local tags    = require("notes-nvim.tags")

-- ─── Public API ──────────────────────────────────────────────────────────────

--- Create a note pre-populated with the current visual selection as a code block.
--- Prompts for a note name. Includes source file path and line range as context.
function M.note_from_selection()
  local bufname  = vim.api.nvim_buf_get_name(0)
  local filetype = vim.bo.filetype
  local start_ln = vim.fn.line("'<")
  local end_ln   = vim.fn.line("'>")
  local lines    = vim.api.nvim_buf_get_lines(0, start_ln - 1, end_ln, false)

  vim.ui.input({ prompt = "Note name: " }, function(input)
    if not input or input == "" then return end
    local filepath = core.get_note_path(input)
    local is_new   = vim.fn.filereadable(filepath) == 0

    vim.fn.mkdir(vim.fn.fnamemodify(filepath, ":h"), "p")
    vim.cmd(config.options.open_mode .. " " .. vim.fn.fnameescape(filepath))
    local buf = vim.api.nvim_get_current_buf()
    vim.bo[buf].modifiable = true

    local rel_src  = vim.fn.fnamemodify(bufname, ":~:.")
    local header   = is_new
      and string.format("# %s\n\nCreated: %s\n\n", input, os.date("%Y-%m-%d"))
      or ""
    local src_line = string.format("Source: `%s` lines %d–%d\n", rel_src, start_ln, end_ln)
    local fence    = "```" .. (filetype ~= "" and filetype or "")
    local block    = header .. src_line .. "\n"
      .. fence .. "\n"
      .. table.concat(lines, "\n") .. "\n"
      .. "```\n"

    local existing = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    if #existing == 1 and existing[1] == "" then
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(block, "\n", { plain = true }))
    else
      vim.api.nvim_buf_set_lines(buf, -1, -1, false, vim.split("\n" .. block, "\n", { plain = true }))
    end
  end)
end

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

--- Rename the current note and rewrite all links to it in the project notes dir.
---@param new_name? string new stem; prompts if nil
function M.rename_note(new_name)
  if new_name and new_name ~= "" then
    core.rename_note(new_name)
  else
    local cur = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":t:r")
    vim.ui.input({ prompt = "Rename to: ", default = cur }, function(input)
      if input and input ~= "" then
        core.rename_note(input)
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

--- Show recently opened notes (filtered from vim.v.oldfiles).
function M.open_recent()
  local notes_dir = config.options.notes_dir
  -- normalize: expand ~ so prefix match works
  local dir = vim.fn.expand(notes_dir):gsub("/$", "")

  local recent = vim.tbl_filter(function(f)
    return vim.startswith(f, dir) and vim.fn.filereadable(f) == 1
  end, vim.v.oldfiles or {})

  if #recent == 0 then
    vim.notify("notes-nvim: no recently opened notes found", vim.log.levels.INFO)
    return
  end

  local labels = {}
  for _, f in ipairs(recent) do
    labels[#labels + 1] = vim.fn.fnamemodify(f, ":~")
  end
  vim.ui.select(labels, { prompt = "Recent notes: " }, function(_, idx)
    if idx then core.open_note(recent[idx]) end
  end)
end

--- Find notes by tag, scoped to the current project.
function M.find_by_tag()
  tags.find_by_tag("project")
end

--- Find notes by tag across all projects.
function M.find_by_tag_all()
  tags.find_by_tag("all")
end

--- Open the notes directory in a file browser.
--- Auto-detects: oil > nvim-tree > neo-tree > netrw.
--- Can be overridden via config.browse_command.
function M.browse()
  local dir = core.get_project_notes_dir()

  -- user-supplied override
  if type(config.options.browse_command) == "function" then
    config.options.browse_command(dir)
    return
  end

  -- oil.nvim
  local ok_oil, oil = pcall(require, "oil")
  if ok_oil then
    oil.open(dir)
    return
  end

  -- nvim-tree
  local ok_tree, api = pcall(require, "nvim-tree.api")
  if ok_tree then
    api.tree.open({ path = dir, find_file = false })
    return
  end

  -- neo-tree
  if pcall(require, "neo-tree") then
    vim.cmd("Neotree dir=" .. vim.fn.fnameescape(dir) .. " reveal")
    return
  end

  -- netrw fallback (only if not disabled)
  if vim.g.loaded_netrw ~= 1 then
    vim.cmd("Explore " .. vim.fn.fnameescape(dir))
    return
  end

  -- nothing available — notify user
  vim.notify(
    "notes-nvim: no file browser found.\n"
    .. "Install oil.nvim, nvim-tree, or neo-tree, or set config.browse_command.\n"
    .. "Notes dir: " .. dir,
    vim.log.levels.WARN
  )
end

-- ─── Keymaps ─────────────────────────────────────────────────────────────────

local function setup_keymaps(km)
  if km == false then return end

  local map = function(lhs, fn, desc)
    if lhs then
      vim.keymap.set("n", lhs, fn, { desc = desc, silent = true })
    end
  end

  -- visual mode keymap for selection → note
  -- Must use :<C-u> to exit visual mode first so '< and '> marks are set
  if km.note_from_selection then
    vim.keymap.set("v", km.note_from_selection,
      ":<C-u>lua require('notes-nvim').note_from_selection()<CR>",
      { desc = "Notes: create note from selection", silent = true })
  end

  map(km.open_note,     M.open_note,           "Notes: open/create note")
  map(km.open_today,    M.open_today,          "Notes: today's daily note")
  map(km.project_index, M.open_project_index,  "Notes: project index")
  map(km.find_project,  M.find_project,         "Notes: find in project")
  map(km.find_all,      M.find_all,             "Notes: find all")
  map(km.open_recent,   M.open_recent,          "Notes: recent notes")
  map(km.grep_project,  M.grep_project,         "Notes: grep in project")
  map(km.grep_all,      M.grep_all,             "Notes: grep all")
  map(km.browse,        M.browse,               "Notes: browse")
end

--- Register the <leader>n group label with which-key if available.
--- Supports both which-key v3 (wk.add) and v2 (wk.register).
--- Deferred via vim.schedule so this works even when notes-nvim loads
--- before which-key in the same VeryLazy batch.
local function setup_whichkey(prefix)
  vim.schedule(function()
    local ok, wk = pcall(require, "which-key")
    if not ok then return end
    if type(wk.add) == "function" then
      -- v3 API
      wk.add({ { prefix, group = "Notes" } })
    elseif type(wk.register) == "function" then
      -- v2 API
      wk.register({ [prefix] = { name = "Notes" } })
    end
  end)
end

-- ─── Setup ───────────────────────────────────────────────────────────────────

---@param opts? table
function M.setup(opts)
  config.setup(opts)
  setup_keymaps(config.options.keymaps)
  -- infer the group prefix from the first keymap that has a <leader>n prefix
  local km = config.options.keymaps
  if km and km ~= false then
    local any = km.open_note or km.open_today or km.find_project or km.find_all
    if any then
      local prefix = any:match("^(<leader>%a)")
      if prefix then setup_whichkey(prefix) end
    end
  end
end

return M
