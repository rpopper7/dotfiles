local map = vim.keymap.set

vim.g.mapleader = " "

map("n", "<leader>w", vim.cmd.write, { desc = "Save file" })
map("n", "<leader>q", vim.cmd.quit, { desc = "Quit" })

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

-- clicking in the text starts typing there; dragging still selects
map("n", "<LeftRelease>", function()
    local pos = vim.fn.getmousepos()
    local win = pos.winid
    if win == 0 or vim.bo[vim.api.nvim_win_get_buf(win)].buftype ~= "" or pos.line == 0 then
        return -- not a file's text: sidebar, tabs, help...
    end
    if pos.wincol <= vim.fn.getwininfo(win)[1].textoff then
        return -- line numbers and fold arrows
    end
    vim.cmd(pos.column > #vim.fn.getline(pos.line) and "startinsert!" or "startinsert")
end, { desc = "Click to type" })
vim.api.nvim_create_autocmd("WinEnter", { -- clicking from the text into the sidebar or help leaves Insert mode
    group = vim.api.nvim_create_augroup("keybinds", {}),
    callback = function()
        if not vim.bo.modifiable then
            vim.cmd.stopinsert()
        end
    end,
})

-- deleting, changing or pasting over a selection keeps what's on the clipboard
map("x", "<BS>", '"_d', { desc = "Delete selection" })
map("x", "c", '"_c', { desc = "Change selection" })

local paste = vim.paste
---@diagnostic disable-next-line: duplicate-set-field
vim.paste = function(lines, phase) -- Cmd-V
    -- phase -1 is a whole paste, 1 the first chunk of a long one: only these replace the selection
    local clipboard = (phase == -1 or phase == 1) and vim.fn.getreginfo("+")
    local result = paste(lines, phase)
    if clipboard then
        vim.fn.setreg("+", clipboard)
    end
    return result
end
