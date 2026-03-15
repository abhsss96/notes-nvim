local M = {}

local config = require("notes-nvim.config")

--- Walk up from `start_path` looking for any of the root marker patterns.
--- Returns the directory path if found, nil otherwise.
---@param start_path string absolute path to start from
---@return string|nil
local function find_root(start_path)
  local patterns = config.options.project_root_patterns
  local path = vim.fn.fnamemodify(start_path, ":p:h")

  while true do
    for _, pattern in ipairs(patterns) do
      if vim.fn.glob(path .. "/" .. pattern) ~= "" then
        return path
      end
    end
    local parent = vim.fn.fnamemodify(path, ":h")
    if parent == path then
      -- reached filesystem root without finding a marker
      return nil
    end
    path = parent
  end
end

--- Get the project root for the current buffer.
--- Falls back to cwd if no root marker is found.
---@return string
function M.get_project_root()
  local bufpath = vim.api.nvim_buf_get_name(0)
  local start = (bufpath ~= "" and vim.fn.filereadable(bufpath) == 1)
    and bufpath
    or vim.fn.getcwd()
  return find_root(start) or vim.fn.getcwd()
end

--- Get the project name (basename of project root).
---@return string
function M.get_project_name()
  return vim.fn.fnamemodify(M.get_project_root(), ":t")
end

--- Get the notes directory scoped to the current project.
--- Creates it if it doesn't exist.
---@return string
function M.get_project_notes_dir()
  local dir = config.options.notes_dir .. "/" .. M.get_project_name()
  vim.fn.mkdir(dir, "p")
  return dir
end

--- Get the global notes directory, creating it if needed.
---@return string
function M.get_notes_dir()
  local dir = config.options.notes_dir
  vim.fn.mkdir(dir, "p")
  return dir
end

--- Resolve a note filename to a full path inside the project notes dir.
--- Adds the configured extension if the filename has none.
---@param filename string
---@return string
function M.get_note_path(filename)
  local ext = config.options.note_extension
  if vim.fn.fnamemodify(filename, ":e") == "" then
    filename = filename .. ext
  end
  return M.get_project_notes_dir() .. "/" .. filename
end

--- Open (or create) a note file at `filepath`.
--- If the file is new, applies the template.
---@param filepath string absolute path
---@param title? string title passed to the template (defaults to filename stem)
function M.open_note(filepath, title)
  local is_new = vim.fn.filereadable(filepath) == 0

  -- ensure parent directory exists
  vim.fn.mkdir(vim.fn.fnamemodify(filepath, ":h"), "p")

  local open_cmd = config.options.open_mode
  vim.cmd(open_cmd .. " " .. vim.fn.fnameescape(filepath))

  if is_new then
    local stem = vim.fn.fnamemodify(filepath, ":t:r")
    local ctx = {
      title    = title or stem,
      filepath = filepath,
      project  = M.get_project_name(),
      date     = os.date("%Y-%m-%d"),
    }
    local content = config.options.template(ctx)
    if content and content ~= "" then
      local lines = vim.split(content, "\n", { plain = true })
      vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    end

    -- append a backlink in _index unless this note IS the index
    local index_ext  = config.options.note_extension
    local index_path = M.get_project_notes_dir() .. "/_index" .. index_ext
    if filepath ~= index_path and vim.fn.filereadable(index_path) == 1 then
      local fname    = vim.fn.fnamemodify(filepath, ":t")
      local link     = string.format("- [%s](./%s)", ctx.title, fname)
      local f = io.open(index_path, "a")
      if f then
        f:write(link .. "\n")
        f:close()
      end
    end
  end
end

--- Rename the current note file and update all markdown links pointing to it
--- inside the same project notes directory.
---@param new_name string new filename stem (without extension)
function M.rename_note(new_name)
  local cur_buf  = vim.api.nvim_buf_get_name(0)
  if cur_buf == "" or vim.fn.filereadable(cur_buf) == 0 then
    vim.notify("notes-nvim: current buffer is not a saved file", vim.log.levels.ERROR)
    return
  end

  local ext      = config.options.note_extension
  local old_file = vim.fn.fnamemodify(cur_buf, ":t")         -- e.g. auth.md
  local new_file = new_name .. ext                            -- e.g. authentication.md
  local dir      = vim.fn.fnamemodify(cur_buf, ":h")
  local new_path = dir .. "/" .. new_file

  if vim.fn.filereadable(new_path) == 1 then
    vim.notify("notes-nvim: " .. new_file .. " already exists", vim.log.levels.ERROR)
    return
  end

  -- rename on disk
  local ok, err = os.rename(cur_buf, new_path)
  if not ok then
    vim.notify("notes-nvim: rename failed — " .. (err or ""), vim.log.levels.ERROR)
    return
  end

  -- rewrite links in all notes in the same directory
  local all = vim.fn.glob(dir .. "/*" .. ext, false, true)
  local old_pattern = vim.fn.fnameescape(old_file):gsub("%.", "%%.")
  for _, f in ipairs(all) do
    local lines = {}
    local changed = false
    for line in io.lines(f) do
      local new_line = line:gsub("%(%./" .. old_file .. "%)", "(./" .. new_file .. ")")
      if new_line ~= line then changed = true end
      lines[#lines + 1] = new_line
    end
    if changed then
      local fh = io.open(f, "w")
      if fh then
        fh:write(table.concat(lines, "\n") .. "\n")
        fh:close()
      end
    end
  end
  _ = old_pattern -- suppress unused warning

  -- reload buffer to new file
  vim.cmd("edit " .. vim.fn.fnameescape(new_path))
  vim.notify("notes-nvim: renamed to " .. new_file, vim.log.levels.INFO)
end

--- Open (or create) today's daily note.
--- Stored in a global daily_dir (default <notes_dir>/daily), not per-project.
function M.open_today()
  local ext      = config.options.note_extension
  local date     = os.date("%Y-%m-%d")
  local dir      = config.options.daily_dir
  vim.fn.mkdir(dir, "p")
  local filepath = dir .. "/" .. date .. ext
  M.open_note(filepath, date)
end

--- Open (or create) the project index note (_index.<ext> in the project notes dir).
function M.open_project_index()
  local ext = config.options.note_extension
  local filepath = M.get_project_notes_dir() .. "/_index" .. ext
  M.open_note(filepath, M.get_project_name() .. " Index")
end

return M
