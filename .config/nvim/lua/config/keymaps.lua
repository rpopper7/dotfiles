-- keys that work everywhere
local map = vim.keymap.set

vim.g.mapleader = " "

map("n", "<leader>w", vim.cmd.write, { desc = "Save file" })
map("n", "<leader>q", vim.cmd.qall, { desc = "Quit Neovim" }) -- asks first if anything is unsaved
map("n", "<Esc>", "<Cmd>nohlsearch<CR><Esc>", { desc = "Clear search highlights" })

map({ "n", "i", "v" }, "<C-s>", vim.cmd.write, { desc = "Save file" })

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
