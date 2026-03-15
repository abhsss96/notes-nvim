# Changelog

All notable changes to notes-nvim will be documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Changed
- Daily notes now go into a global `daily_dir` (default `<notes_dir>/daily`) instead of the per-project folder — all projects share one daily log

### Added
- `daily_dir` config option to override the daily notes directory

---

## [1.0.0] — 2026-03-15

Initial release.

### Added

- **Project-scoped notes** — each project gets its own subfolder under `notes_dir`, named after the project root
- **Global search** — fuzzy-find across all notes from every project
- **Project root detection** — walks up from the current file looking for `.git`, `package.json`, `Cargo.toml`, `go.mod`, and other markers
- **Auto index** — `_index.md` created per project; new notes are automatically linked in it
- **Daily note** (`:NoteToday`, `<leader>nt`) — opens `YYYY-MM-DD.md` for the current project
- **Note from visual selection** (`<leader>ns`) — creates a note pre-populated with selected code in a fenced block, including source file and line range
- **`:NoteRename`** — renames the current note file and rewrites all markdown links pointing to it
- **Tag support** (`:NoteFindByTag`, `:NoteFindByTagAll`) — parses `#hashtags` and YAML frontmatter `tags:` fields
- **Recently opened notes** (`:NoteRecent`, `<leader>nr`) — filtered from `vim.v.oldfiles`
- **Picker support** — auto-detects snacks.nvim → telescope.nvim → fzf-lua → builtin (`vim.ui.select`)
- **Browse** (`:NoteBrowse`, `<leader>nb`) — opens notes folder in oil.nvim → nvim-tree → neo-tree → netrw; customisable via `browse_command`
- **which-key integration** — registers `<leader>n` group label automatically (v2 and v3 API)
- **snacks.dashboard integration** — `require("notes-nvim.dashboard").snacks_section()` for recent notes on the dashboard
- **`:checkhealth notes-nvim`** — checks Neovim version, notes directory, active picker, and optional integrations
- **Configurable template** — receives `{ title, filepath, project, date }` context
- **All keymaps configurable** — set any keymap to `false` to disable, or `keymaps = false` to disable all
