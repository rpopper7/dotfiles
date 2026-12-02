vim.g.mapleader = " " -- leader key is Space

vim.keymap.set("n", "<leader>cd", vim.cmd.Ex, { desc = "File explorer" })
vim.keymap.set("n", "<leader>w", vim.cmd.write, { desc = "Save file" })
vim.keymap.set("n", "<leader>q", vim.cmd.quit, { desc = "Quit" })
