-- how the mouse works in a file window
local windows = require("util.windows")
local M = {}

local menu_chosen_at = 0

-- right_click_menu.lua calls this when an item is picked, so the button's release doesn't start typing
function M.menu_item_chosen()
    menu_chosen_at = vim.uv.now()
end

vim.keymap.set("n", "<LeftRelease>", function()
    local pos = vim.fn.getmousepos()
    local from_menu = vim.uv.now() - menu_chosen_at < 1000 -- the pick's own release comes right after it
    menu_chosen_at = 0
    if pos.winid == 0 or not windows.is_file(pos.winid) or pos.line == 0 then
        return -- sidebar, tabs, help...
    end
    if from_menu or pos.wincol <= vim.fn.getwininfo(pos.winid)[1].textoff then
        return -- a menu item, or line numbers and fold arrows
    end
    -- the press usually moves the cursor here already, but not when it closed a right-click menu
    vim.api.nvim_set_current_win(pos.winid)
    vim.api.nvim_win_set_cursor(pos.winid, { pos.line, pos.column - 1 })
    -- past the end of the line, type after its last character
    vim.cmd(pos.column > #vim.fn.getline(pos.line) and "startinsert!" or "startinsert")
end, { desc = "Click to type" })

vim.keymap.set("i", "<RightMouse>", "<Esc><RightMouse>", { desc = "Right-click leaves typing first" })

-- clicking from the text into the sidebar or help leaves typing
vim.api.nvim_create_autocmd("WinEnter", {
    group = vim.api.nvim_create_augroup("file_mouse", {}),
    callback = function()
        if not vim.bo.modifiable then
            vim.cmd.stopinsert()
        end
    end,
})

return M
