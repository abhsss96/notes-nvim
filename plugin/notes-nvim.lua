-- notes-nvim: plugin entry point
-- This file is sourced automatically by Neovim's plugin loader.
-- Actual setup is deferred to the user's config via require("notes-nvim").setup()

if vim.g.loaded_notes_nvim then return end
vim.g.loaded_notes_nvim = true

-- Register user commands so the plugin is usable even without keymaps.
vim.api.nvim_create_user_command("Note", function(opts)
  require("notes-nvim").open_note(opts.args ~= "" and opts.args or nil)
end, {
  nargs = "?",
  desc  = "Open or create a note in the current project",
})

vim.api.nvim_create_user_command("NoteRename", function(opts)
  require("notes-nvim").rename_note(opts.args ~= "" and opts.args or nil)
end, { nargs = "?", desc = "Rename the current note and update all links to it" })

vim.api.nvim_create_user_command("NoteToday", function()
  require("notes-nvim").open_today()
end, { desc = "Open today's daily note for the current project" })

vim.api.nvim_create_user_command("NoteIndex", function()
  require("notes-nvim").open_project_index()
end, { desc = "Open the project index note" })

vim.api.nvim_create_user_command("NoteFind", function()
  require("notes-nvim").find_project()
end, { desc = "Fuzzy-find notes in the current project" })

vim.api.nvim_create_user_command("NoteRecent", function()
  require("notes-nvim").open_recent()
end, { desc = "Browse recently opened notes" })

vim.api.nvim_create_user_command("NoteFindAll", function()
  require("notes-nvim").find_all()
end, { desc = "Fuzzy-find all notes" })

vim.api.nvim_create_user_command("NoteGrep", function()
  require("notes-nvim").grep_project()
end, { desc = "Grep notes in the current project" })

vim.api.nvim_create_user_command("NoteFindByTag", function()
  require("notes-nvim").find_by_tag()
end, { desc = "Find notes in current project by tag" })

vim.api.nvim_create_user_command("NoteFindByTagAll", function()
  require("notes-nvim").find_by_tag_all()
end, { desc = "Find notes across all projects by tag" })

vim.api.nvim_create_user_command("NoteGrepAll", function()
  require("notes-nvim").grep_all()
end, { desc = "Grep all notes" })

vim.api.nvim_create_user_command("NoteFromSelection", function(opts)
  -- pass range so it works when called with :'<,'>NoteFromSelection
  require("notes-nvim").note_from_selection()
end, { range = true, desc = "Create a note from the current visual selection" })

vim.api.nvim_create_user_command("NoteBrowse", function()
  require("notes-nvim").browse()
end, { desc = "Browse the current project notes directory" })
