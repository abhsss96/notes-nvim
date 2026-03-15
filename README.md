# notes-nvim

Project-scoped and global note management for Neovim — without ever leaving your editor.

## How it works

All notes live in a single directory outside your projects (default `~/notes`).
Each project automatically gets its own sub-folder named after the project root:

```
~/notes/
  daily/           ← all daily notes (global, shared across projects)
    2026-03-15.md
    2026-03-16.md
  my-api/          ← notes for the "my-api" project
    _index.md      ← auto-created project index
    auth.md
  dotfiles/
    _index.md
    zsh.md
```

Two search modes are provided:
- **Project-scoped** — only notes that belong to the current project
- **Global** — all notes across every project

## Requirements

- Neovim >= 0.9
- A fuzzy picker (optional but recommended): [snacks.nvim](https://github.com/folke/snacks.nvim), [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim), or [fzf-lua](https://github.com/ibhagwan/fzf-lua)

## Installation

**lazy.nvim**
```lua
{
  "abhsss96/notes-nvim",
  opts = {
    notes_dir = "~/notes",
  },
}
```

**packer.nvim**
```lua
use {
  "your-username/notes-nvim",
  config = function()
    require("notes-nvim").setup({
      notes_dir = "~/notes",
    })
  end,
}
```

**Manual**
```lua
-- After adding the plugin to your runtimepath:
require("notes-nvim").setup()
```

## Commands

| Command | Description |
|---------|-------------|
| `:Note [name]` | Open or create a note in the current project (prompts if no name given) |
| `:NoteToday` | Open today's daily note for the current project |
| `:NoteIndex` | Open the project index note (`_index.md`) |
| `:NoteFind` | Fuzzy-find notes scoped to the current project |
| `:NoteFindAll` | Fuzzy-find all notes across every project |
| `:NoteGrep` | Live-grep inside the current project's notes |
| `:NoteGrepAll` | Live-grep across all notes |
| `:NoteFindByTag` | Pick a tag, then open matching notes (current project) |
| `:NoteFindByTagAll` | Pick a tag, then open matching notes (all projects) |
| `:NoteRecent` | Browse recently opened notes |
| `:NoteRename [name]` | Rename the current note and update all links to it |
| `:NoteFromSelection` | Create a note from the current visual selection |
| `:NoteBrowse` | Open the project notes folder in netrw / oil.nvim |

## Default Keymaps

All keymaps are in normal mode under `<leader>n`. Register with which-key automatically if available.

| Key | Action |
|-----|--------|
| `<leader>no` | Open / create a note |
| `<leader>nt` | Today's daily note |
| `<leader>ni` | Project index note |
| `<leader>np` | Find notes in project |
| `<leader>na` | Find all notes |
| `<leader>nr` | Recent notes |
| `<leader>nb` | Browse project notes |

Visual mode:

| Key | Action |
|-----|--------|
| `<leader>ns` | Create note from selected text (pastes selection as a code block) |

Set `keymaps = false` to disable all default keymaps, or set individual keys to `false`.

## Full Configuration

```lua
require("notes-nvim").setup({
  -- Root directory where all notes are stored
  notes_dir = "~/notes",

  -- Directory for daily notes — global, shared across all projects.
  -- Defaults to <notes_dir>/daily. Set to any path to override.
  daily_dir = nil,

  -- Default extension for new notes
  note_extension = ".md",

  -- How to open note files: "edit" | "split" | "vsplit" | "tabedit"
  open_mode = "edit",

  -- Fuzzy picker: "auto" | "snacks" | "telescope" | "fzf-lua" | "builtin"
  -- "auto" detects in order: snacks > telescope > fzf-lua > builtin
  picker = "auto",

  -- Patterns used to detect the project root (walks up from current file)
  project_root_patterns = {
    ".git", ".hg", "package.json", "Cargo.toml",
    "go.mod", "mix.exs", "pyproject.toml", "setup.py", "Makefile",
  },

  -- Template for new note files
  -- ctx = { title, filepath, project, date }
  template = function(ctx)
    return string.format("# %s\n\nCreated: %s\n\n", ctx.title, ctx.date)
  end,

  -- Keymaps (false = disable all, per-key false = disable that key)
  keymaps = {
    open_note     = "<leader>no",
    open_today    = "<leader>nt",
    project_index = "<leader>ni",
    find_project  = "<leader>np",
    find_all      = "<leader>na",
    open_recent   = "<leader>nr",
    browse        = "<leader>nb",
    note_from_selection = "<leader>ns",  -- visual mode
  },
})
```

## Pickers

| Picker | `find` | `grep` | Notes |
|--------|--------|--------|-------|
| snacks | ✓ | ✓ | Auto-detected first |
| telescope | ✓ | ✓ | Auto-detected second |
| fzf-lua | ✓ | ✓ | Auto-detected third |
| builtin | ✓ | ✗ | Always available, uses `vim.ui.select` |

## snacks.dashboard Integration

Add a "Recent Notes" section to your snacks dashboard:

```lua
require("snacks").setup({
  dashboard = {
    sections = {
      -- ... your other sections ...
      require("notes-nvim.dashboard").snacks_section(),
    },
  },
})
```

## Health Check

Run `:checkhealth notes-nvim` to verify your setup — it checks the notes directory,
active picker, Neovim version, and optional integrations.

## License

MIT
