local M = {}

M.defaults = {
  -- Root directory where all notes are stored
  notes_dir = "~/notes",

  -- Directory for daily notes (global, not per-project).
  -- Defaults to <notes_dir>/daily — set to any absolute path to override.
  daily_dir = nil,

  -- Default extension for new notes
  note_extension = ".md",

  -- How to open note files: "edit" | "split" | "vsplit" | "tabedit"
  open_mode = "edit",

  -- Custom command to open the notes directory in a file browser.
  -- Called with the directory path as the only argument.
  -- If nil, auto-detects: oil > nvim-tree > neo-tree > netrw Explore
  -- Example: browse_command = function(dir) vim.cmd("Explore " .. vim.fn.fnameescape(dir)) end
  browse_command = nil,

  -- Picker for fuzzy finding: "auto" | "telescope" | "fzf-lua" | "builtin"
  -- "auto" will detect in order: telescope > fzf-lua > builtin
  picker = "auto",

  -- Patterns used to detect the project root (walks up from current file)
  project_root_patterns = {
    ".git",
    ".hg",
    "package.json",
    "Cargo.toml",
    "go.mod",
    "mix.exs",
    "pyproject.toml",
    "setup.py",
    "Makefile",
  },

  -- Viewers for specific note extensions.
  -- "auto"             → detect best available viewer
  -- "render-markdown"  → render-markdown.nvim (inline rendering)
  -- "markview"         → markview.nvim (inline rendering)
  -- "glow"             → glow.nvim (floating window)
  -- "none"             → just open with syntax highlight
  viewers = {
    [".md"]   = "auto",
    [".org"]  = "auto",
    [".norg"] = "auto",
    [".rst"]  = "none",
    [".txt"]  = "none",
  },

  -- Template called when a new note file is created.
  -- Receives ctx = { title = string, filepath = string, project = string }
  -- Return a string to write as the initial file content.
  template = function(ctx)
    return string.format("# %s\n\nCreated: %s\n\n", ctx.title, os.date("%Y-%m-%d"))
  end,

  -- Keymaps (set to false to disable all keymaps)
  keymaps = {
    open_note     = "<leader>no", -- open/create note for current file
    open_today    = "<leader>nt", -- open today's daily note
    project_index = "<leader>ni", -- open project _index note
    find_project  = "<leader>np", -- fuzzy find notes in current project
    find_all      = "<leader>na", -- fuzzy find all notes
    open_recent   = "<leader>nr", -- recently opened notes
    browse        = "<leader>nb", -- open notes in file tree
    note_from_selection = "<leader>ns", -- (visual) create note from selection
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
  M.options.notes_dir = vim.fn.expand(M.options.notes_dir)
  -- resolve daily_dir: explicit value or fall back to <notes_dir>/daily
  if M.options.daily_dir then
    M.options.daily_dir = vim.fn.expand(M.options.daily_dir)
  else
    M.options.daily_dir = M.options.notes_dir .. "/daily"
  end
end

return M
