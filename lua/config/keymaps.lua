-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
vim.keymap.set("n", "<leader>ci", function()
  if vim.bo.filetype == "python" then
    require("python_import.api").add_import_current_word_and_notify()
  else
    vim.notify("Python import only available in Python files", vim.log.levels.WARN)
  end
end, { desc = "Add Python Import" })
