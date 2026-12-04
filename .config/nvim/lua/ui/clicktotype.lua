-- clicking in a file's text starts typing there, like other editors; dragging still selects
local wins = require("util.wins")
local M = {}

-- STATE
local menu_chosen_at = 0

-- PUBLIC
-- menu.lua calls this when an item is picked, so the button's release doesn't start typing
function M.menu_item_chosen()
    menu_chosen_at = vim.uv.now()
end

-- KEYS
vim.keymap.set("n", "<LeftRelease>", function()
    local pos = vim.fn.getmousepos()
    local from_menu = vim.uv.now() - menu_chosen_at < 1000
    menu_chosen_at = 0
    if pos.winid == 0 or not wins.is_file(pos.winid) or pos.line == 0 then
        return -- sidebar, tabs, help...
    end
    if from_menu or pos.wincol <= vim.fn.getwininfo(pos.winid)[1].textoff then
        return -- a menu item, or line numbers and fold arrows
    end
    -- clicking off an open right-click menu: the menu took the press, so move the cursor here now
    vim.api.nvim_set_current_win(pos.winid)
    vim.api.nvim_win_set_cursor(pos.winid, { pos.line, pos.column - 1 })
    vim.cmd(pos.column > #vim.fn.getline(pos.line) and "startinsert!" or "startinsert")
end, { desc = "Click to type" })

vim.keymap.set("i", "<RightMouse>", "<Esc><RightMouse>", { desc = "Right-click leaves typing first" })

-- AUTOCMDS
-- clicking from the text into the sidebar or help leaves typing
vim.api.nvim_create_autocmd("WinEnter", {
    group = vim.api.nvim_create_augroup("clicktotype", {}),
    callback = function()
        if not vim.bo.modifiable then
            vim.cmd.stopinsert()
        end
    end,
})

return M
