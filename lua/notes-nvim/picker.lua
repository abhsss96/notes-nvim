local M = {}

local config = require("notes-nvim.config")
local core   = require("notes-nvim.core")

-- ─── Picker detection ────────────────────────────────────────────────────────

local function has(plugin)
  return pcall(require, plugin)
end

--- Resolve which picker backend to use.
---@return "snacks"|"telescope"|"fzf-lua"|"builtin"
local function resolve_picker()
  local p = config.options.picker
  if p ~= "auto" then return p end
  if has("snacks")    then return "snacks"    end
  if has("telescope") then return "telescope" end
  if has("fzf-lua")   then return "fzf-lua"   end
  return "builtin"
end

-- ─── snacks.nvim ─────────────────────────────────────────────────────────────

local function snacks_find(dir, prompt)
  local ok, snacks = pcall(require, "snacks")
  if not ok then
    vim.notify("notes-nvim: snacks.nvim not found", vim.log.levels.ERROR)
    return
  end
  snacks.picker.files({ title = prompt, cwd = dir })
end

local function snacks_grep(dir, prompt)
  local ok, snacks = pcall(require, "snacks")
  if not ok then
    vim.notify("notes-nvim: snacks.nvim not found", vim.log.levels.ERROR)
    return
  end
  snacks.picker.grep({ title = prompt, cwd = dir })
end

-- ─── Telescope ───────────────────────────────────────────────────────────────

local function telescope_find(dir, prompt)
  local ok, builtin = pcall(require, "telescope.builtin")
  if not ok then
    vim.notify("notes-nvim: telescope not found", vim.log.levels.ERROR)
    return
  end
  builtin.find_files({
    prompt_title = prompt,
    cwd          = dir,
    hidden       = false,
  })
end

local function telescope_grep(dir, prompt)
  local ok, builtin = pcall(require, "telescope.builtin")
  if not ok then
    vim.notify("notes-nvim: telescope not found", vim.log.levels.ERROR)
    return
  end
  builtin.live_grep({
    prompt_title  = prompt,
    search_dirs   = { dir },
  })
end

-- ─── fzf-lua ─────────────────────────────────────────────────────────────────

local function fzflua_find(dir, prompt)
  local ok, fzf = pcall(require, "fzf-lua")
  if not ok then
    vim.notify("notes-nvim: fzf-lua not found", vim.log.levels.ERROR)
    return
  end
  fzf.files({ prompt = prompt .. "> ", cwd = dir })
end

local function fzflua_grep(dir, prompt)
  local ok, fzf = pcall(require, "fzf-lua")
  if not ok then
    vim.notify("notes-nvim: fzf-lua not found", vim.log.levels.ERROR)
    return
  end
  fzf.live_grep({ prompt = prompt .. "> ", cwd = dir })
end

-- ─── Built-in (vim.ui.select) ────────────────────────────────────────────────

--- Recursively collect files under `dir` matching the configured extension.
local function collect_files(dir)
  local ext = config.options.note_extension
  local pattern = dir .. "/**/*" .. ext
  local files = vim.fn.glob(pattern, false, true)
  -- also grab files directly in dir (glob with ** may miss depth-0 on some systems)
  local shallow = vim.fn.glob(dir .. "/*" .. ext, false, true)
  local seen = {}
  local result = {}
  for _, f in ipairs(vim.list_extend(shallow, files)) do
    if not seen[f] then
      seen[f] = true
      result[#result + 1] = f
    end
  end
  table.sort(result)
  return result
end

local function builtin_find(dir, prompt)
  local files = collect_files(dir)
  if #files == 0 then
    vim.notify("notes-nvim: no notes found in " .. dir, vim.log.levels.INFO)
    return
  end
  -- show relative paths for readability
  local labels = {}
  for _, f in ipairs(files) do
    labels[#labels + 1] = vim.fn.fnamemodify(f, ":~")
  end
  vim.ui.select(labels, { prompt = prompt .. ": " }, function(choice, idx)
    if choice then
      core.open_note(files[idx])
    end
  end)
end

-- ─── Public API ──────────────────────────────────────────────────────────────

--- Fuzzy-find notes scoped to the current project.
function M.find_project_notes()
  local dir    = core.get_project_notes_dir()
  local name   = core.get_project_name()
  local prompt = "Notes: " .. name
  local picker = resolve_picker()

  if picker == "snacks" then
    snacks_find(dir, prompt)
  elseif picker == "telescope" then
    telescope_find(dir, prompt)
  elseif picker == "fzf-lua" then
    fzflua_find(dir, prompt)
  else
    builtin_find(dir, prompt)
  end
end

--- Fuzzy-find all notes across the entire notes directory.
function M.find_all_notes()
  local dir    = core.get_notes_dir()
  local prompt = "All Notes"
  local picker = resolve_picker()

  if picker == "snacks" then
    snacks_find(dir, prompt)
  elseif picker == "telescope" then
    telescope_find(dir, prompt)
  elseif picker == "fzf-lua" then
    fzflua_find(dir, prompt)
  else
    builtin_find(dir, prompt)
  end
end

--- Live-grep inside the current project's notes.
function M.grep_project_notes()
  local dir    = core.get_project_notes_dir()
  local name   = core.get_project_name()
  local prompt = "Grep Notes: " .. name
  local picker = resolve_picker()

  if picker == "snacks" then
    snacks_grep(dir, prompt)
  elseif picker == "telescope" then
    telescope_grep(dir, prompt)
  elseif picker == "fzf-lua" then
    fzflua_grep(dir, prompt)
  else
    vim.notify("notes-nvim: grep requires snacks, telescope, or fzf-lua", vim.log.levels.WARN)
  end
end

--- Live-grep across all notes.
function M.grep_all_notes()
  local dir    = core.get_notes_dir()
  local prompt = "Grep All Notes"
  local picker = resolve_picker()

  if picker == "snacks" then
    snacks_grep(dir, prompt)
  elseif picker == "telescope" then
    telescope_grep(dir, prompt)
  elseif picker == "fzf-lua" then
    fzflua_grep(dir, prompt)
  else
    vim.notify("notes-nvim: grep requires snacks, telescope, or fzf-lua", vim.log.levels.WARN)
  end
end

return M
