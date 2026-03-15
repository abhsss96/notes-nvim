local M = {}

local function check_nvim_version()
  vim.health.start("notes-nvim: Neovim version")
  if vim.fn.has("nvim-0.9") == 1 then
    vim.health.ok("Neovim >= 0.9")
  else
    vim.health.error("Neovim >= 0.9 is required")
  end
end

local function check_notes_dir()
  vim.health.start("notes-nvim: Notes directory")
  local ok, config = pcall(require, "notes-nvim.config")
  if not ok or not config.options or not config.options.notes_dir then
    vim.health.warn("Plugin not set up yet — call require('notes-nvim').setup()")
    return
  end

  local dir = config.options.notes_dir
  vim.health.info("notes_dir = " .. dir)

  if vim.fn.isdirectory(dir) == 1 then
    vim.health.ok("Directory exists")
    -- write-test
    local test = dir .. "/.notes_nvim_write_test"
    local f = io.open(test, "w")
    if f then
      f:close()
      os.remove(test)
      vim.health.ok("Directory is writable")
    else
      vim.health.error("Directory is not writable")
    end
  else
    vim.health.warn("Directory does not exist yet — it will be created on first use")
  end
end

local function check_picker()
  vim.health.start("notes-nvim: Picker")
  local ok, config = pcall(require, "notes-nvim.config")
  local setting = (ok and config.options and config.options.picker) or "auto"
  vim.health.info("picker setting = " .. setting)

  local has_snacks    = pcall(require, "snacks")
  local has_telescope = pcall(require, "telescope")
  local has_fzflua    = pcall(require, "fzf-lua")

  if has_snacks    then vim.health.ok("snacks.nvim    — found") else vim.health.info("snacks.nvim    — not found") end
  if has_telescope then vim.health.ok("telescope.nvim — found") else vim.health.info("telescope.nvim — not found") end
  if has_fzflua    then vim.health.ok("fzf-lua        — found") else vim.health.info("fzf-lua        — not found") end

  if not has_snacks and not has_telescope and not has_fzflua then
    vim.health.warn("No fuzzy picker found — falling back to vim.ui.select (grep unavailable)")
  end

  -- report what will actually be used
  local resolved
  if setting ~= "auto" then
    resolved = setting
  elseif has_snacks    then resolved = "snacks"
  elseif has_telescope then resolved = "telescope"
  elseif has_fzflua    then resolved = "fzf-lua"
  else                      resolved = "builtin"
  end
  vim.health.info("active picker = " .. resolved)
end

local function check_optional_deps()
  vim.health.start("notes-nvim: Optional integrations")
  local deps = {
    { mod = "which-key",        label = "which-key.nvim  (keymap group label)" },
    { mod = "oil",              label = "oil.nvim        (browse notes dir)"   },
    { mod = "render-markdown",  label = "render-markdown (inline MD preview)"  },
    { mod = "markview",         label = "markview.nvim   (inline MD preview)"  },
  }
  for _, dep in ipairs(deps) do
    if pcall(require, dep.mod) then
      vim.health.ok(dep.label .. " — found")
    else
      vim.health.info(dep.label .. " — not found (optional)")
    end
  end
end

function M.check()
  check_nvim_version()
  check_notes_dir()
  check_picker()
  check_optional_deps()
end

return M
