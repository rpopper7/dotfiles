local map = vim.keymap.set

vim.g.mapleader = " "

map("n", "<leader>w", vim.cmd.write, { desc = "Save file" })
map("n", "<leader>q", vim.cmd.quit, { desc = "Quit" })
map("n", "<Esc>", "<Cmd>nohlsearch<CR><Esc>", { desc = "Clear search highlights" })

-- Ctrl shortcuts that work in every mode; copy and cut take the whole line when nothing is selected
map({ "n", "i", "v" }, "<C-z>", "<Cmd>undo<CR>", { desc = "Undo" })
map({ "n", "i", "v" }, "<C-s>", "<Cmd>write<CR>", { desc = "Save file" })
map({ "n", "i" }, "<C-c>", '<Cmd>normal! "+yy<CR>', { desc = "Copy line" })
map("x", "<C-c>", '"+y', { desc = "Copy selection" })
map({ "n", "i" }, "<C-x>", '<Cmd>normal! "+dd<CR>', { desc = "Cut line" })
map("x", "<C-x>", '"+d', { desc = "Cut selection" })
map("n", "<C-v>", '"+P', { desc = "Paste" })
map("i", "<C-v>", "<C-r><C-o>+", { desc = "Paste" })
map("x", "<C-v>", '"+P', { desc = "Paste over selection" }) -- P keeps the clipboard
map({ "n", "i" }, "<C-f>", "<Esc>/", { desc = "Search in the file" })

-- deleting, changing or pasting over a selection keeps what's on the clipboard
map("x", "<BS>", '"_d', { desc = "Delete selection" })
map("x", "c", '"_c', { desc = "Change selection" })

local default_paste = vim.paste
---@diagnostic disable-next-line: duplicate-set-field
vim.paste = function(lines, phase) -- Cmd-V
    -- phase -1 is a whole paste, 1 the first chunk of a long one: only these replace the selection
    local clipboard = (phase == -1 or phase == 1) and vim.fn.getreginfo("+")
    local result = default_paste(lines, phase)
    if clipboard then
        vim.fn.setreg("+", clipboard)
    end
    return result
end
