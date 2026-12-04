-- mouse moves that other files can watch, and whether a click is being handled
local M = {}

vim.o.mousemoveevent = true -- without it Neovim doesn't report moves

-- STATE
local watchers = {} -- by name, so reloading a file replaces its watcher
local last_key = ""

-- on_key instead of mapping <MouseMove>: a mapping takes the move from the right-click menu, which then closes
local MOUSE_MOVE = vim.keycode("<MouseMove>")
vim.on_key(function(key)
    if key ~= MOUSE_MOVE then
        last_key = key
        return
    end
    local pos = vim.fn.getmousepos()
    for _, watcher in pairs(watchers) do
        watcher(pos)
    end
end, vim.api.nvim_create_namespace("mouse"))

-- PUBLIC
function M.on_move(name, watcher)
    watchers[name] = watcher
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

local CLICK_KEYS = {
    [vim.keycode("<LeftMouse>")] = true,
    [vim.keycode("<MiddleMouse>")] = true,
    [vim.keycode("<RightMouse>")] = true,
}
-- true while a click is being handled, false for a typed key; double and shift clicks end in the button too
function M.clicking()
    return CLICK_KEYS[last_key:sub(-3)] == true
end

return M
