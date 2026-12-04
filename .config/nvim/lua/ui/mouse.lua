-- mouse - click to type, and mouse moves that other files can watch
local wins = require("util.wins")
local M = {}

vim.o.mousemoveevent = true

-- files watching mouse moves, by name so reloading one replaces it
local watchers = {}
function M.on_move(name, fn)
    watchers[name] = fn
end

-- find(pos) gives the window and item under the mouse; redraw(win) runs for the windows it leaves and enters
-- returns a function that gives the hovered window and item
function M.on_hover(name, find, redraw)
    local hovered_win, hovered_item
    M.on_move(name, function(pos)
        local win, item = find(pos)
        if win == hovered_win and item == hovered_item then
            return
        end
        local left_win = hovered_win
        hovered_win, hovered_item = win, item
        for _, changed_win in pairs({ left_win, win }) do
            if vim.api.nvim_win_is_valid(changed_win) then
                redraw(changed_win)
            end
        end
    end)
    return function()
        return hovered_win, hovered_item
    end
end

-- on_key instead of mapping <MouseMove>
-- a mapping takes the move from the right-click menu, which then closes
local mouse_move = vim.keycode("<MouseMove>")
local click_keys = {
    [vim.keycode("<LeftMouse>")] = true,
    [vim.keycode("<MiddleMouse>")] = true,
    [vim.keycode("<RightMouse>")] = true,
}
local last_key = ""
vim.on_key(function(key)
    if key ~= mouse_move then
        last_key = key
        return
    end
    local pos = vim.fn.getmousepos()
    for _, fn in pairs(watchers) do
        fn(pos)
    end
end, vim.api.nvim_create_namespace("mouse"))

-- true while a click is being handled, false for a typed command or key
-- double and shift clicks put a modifier before the button, so check the end
function M.clicking()
    return click_keys[last_key:sub(-3)] == true
end

-- menu.lua calls this when an item is picked, so its button release doesn't start typing
local menu_chosen_at = 0
function M.menu_item_chosen()
    menu_chosen_at = vim.uv.now()
end

-- clicking in a file's text starts typing there, dragging still selects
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

-- clicking from the text into the sidebar or help leaves insert mode
vim.api.nvim_create_autocmd("WinEnter", {
    group = vim.api.nvim_create_augroup("mouse", {}),
    callback = function()
        if not vim.bo.modifiable then
            vim.cmd.stopinsert()
        end
    end,
})

return M
