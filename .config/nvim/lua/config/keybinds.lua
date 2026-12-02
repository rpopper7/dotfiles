vim.g.mapleader = " " -- leader key is Space

vim.keymap.set("n", "<leader>w", vim.cmd.write, { desc = "Save file" })
vim.keymap.set("n", "<leader>q", vim.cmd.quit, { desc = "Quit" })

-- VS Code-style editing, deleting, changing or pasting over selection keeps the clipboard
vim.keymap.set({ "n", "i", "v" }, "<C-_>", "<Cmd>undo<CR>", { desc = "Undo (iTerm sends it for Cmd-Z)" })
vim.keymap.set("v", "<BS>", '"_d', { desc = "Delete selection" })
vim.keymap.set("v", "c", '"_c', { desc = "Change selection" })
local paste = vim.paste
---@diagnostic disable-next-line
vim.paste = function(lines, phase) -- Cmd-V: restore the clipboard after pasting over a selection
    local clipboard = phase < 2 and vim.fn.getreginfo("+")
    local result = paste(lines, phase)
    if clipboard then
        vim.fn.setreg("+", clipboard)
    end
    return result
end
vim.cmd([[aunmenu PopUp.How-to\ disable\ mouse]]) -- remove from the right-click menu

-- horizontal scroll goes the right way with macOS natural scrolling
vim.keymap.set({ "n", "i", "v" }, "<ScrollWheelLeft>", "<ScrollWheelRight>")
vim.keymap.set({ "n", "i", "v" }, "<ScrollWheelRight>", "<ScrollWheelLeft>")
