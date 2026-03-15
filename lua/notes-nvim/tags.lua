local M = {}

local config = require("notes-nvim.config")
local core   = require("notes-nvim.core")

--- Parse tags from a single file.
--- Supports two formats:
---   1. YAML frontmatter:  tags: [foo, bar]  or  tags:\n  - foo
---   2. Inline #hashtags anywhere in the body
---@param filepath string
---@return string[]
local function parse_tags(filepath)
  local tags = {}
  local seen  = {}
  local in_frontmatter = false
  local frontmatter_done = false
  local line_num = 0

  for line in io.lines(filepath) do
    line_num = line_num + 1

    -- detect YAML frontmatter fence (first line must be ---)
    if line_num == 1 then
      if line:match("^%-%-%-") then
        in_frontmatter = true
      end
      goto continue
    end

    if in_frontmatter and not frontmatter_done then
      if line:match("^%-%-%-") or line:match("^%.%.%.") then
        in_frontmatter = false
        frontmatter_done = true
        goto continue
      end
      -- tags: [foo, bar, baz]
      local inline = line:match("^tags:%s*%[(.-)%]")
      if inline then
        for tag in inline:gmatch("[^,%s]+") do
          tag = tag:gsub('"', ''):gsub("'", '')
          if not seen[tag] then seen[tag] = true; tags[#tags + 1] = tag end
        end
      end
      -- tags:\n  - foo
      local list_item = line:match("^%s*%-%s+(.+)")
      if list_item then
        local tag = vim.trim(list_item):gsub('"', ''):gsub("'", '')
        if tag ~= "" and not seen[tag] then seen[tag] = true; tags[#tags + 1] = tag end
      end
      goto continue
    end

    -- inline #hashtags (body)
    for tag in line:gmatch("#([%w_%-]+)") do
      if not seen[tag] then seen[tag] = true; tags[#tags + 1] = tag end
    end

    ::continue::
  end

  return tags
end

--- Collect all notes under `dir` and build a tag → []filepath map.
---@param dir string
---@return table<string, string[]>
local function build_tag_index(dir)
  local ext   = config.options.note_extension
  local files = vim.fn.glob(dir .. "/**/*" .. ext, false, true)
  local shallow = vim.fn.glob(dir .. "/*" .. ext, false, true)
  -- merge, deduplicate
  local seen_f = {}
  local all = {}
  for _, f in ipairs(vim.list_extend(shallow, files)) do
    if not seen_f[f] then seen_f[f] = true; all[#all + 1] = f end
  end

  local index = {}
  for _, f in ipairs(all) do
    local ok, file_tags = pcall(parse_tags, f)
    if ok then
      for _, tag in ipairs(file_tags) do
        if not index[tag] then index[tag] = {} end
        index[tag][#index[tag] + 1] = f
      end
    end
  end
  return index
end

--- Pick a tag then open a matching note.
--- Scope: "project" or "all"
---@param scope? "project"|"all"
function M.find_by_tag(scope)
  local dir = (scope == "all") and core.get_notes_dir() or core.get_project_notes_dir()
  local index = build_tag_index(dir)

  local tag_list = vim.tbl_keys(index)
  if #tag_list == 0 then
    vim.notify("notes-nvim: no tags found in " .. dir, vim.log.levels.INFO)
    return
  end
  table.sort(tag_list)

  vim.ui.select(tag_list, { prompt = "Select tag: " }, function(tag)
    if not tag then return end
    local matches = index[tag]
    if #matches == 1 then
      core.open_note(matches[1])
      return
    end
    local labels = {}
    for _, f in ipairs(matches) do
      labels[#labels + 1] = vim.fn.fnamemodify(f, ":~")
    end
    vim.ui.select(labels, { prompt = "#" .. tag .. " — select note: " }, function(_, idx)
      if idx then core.open_note(matches[idx]) end
    end)
  end)
end

return M
