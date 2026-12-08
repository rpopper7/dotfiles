-- mouse moves that other files can watch, and which list row is under the mouse
local M = {}

vim.o.mousemoveevent = true -- without it Neovim doesn't report moves

local MOUSE_MOVE = vim.keycode("<MouseMove>")
local watchers = {} -- by name, so reloading a file replaces its watcher

-- on_key instead of mapping <MouseMove>: a mapping takes the move from the right-click menu, which then closes
vim.on_key(function(key)
    if key ~= MOUSE_MOVE then
        return
    end
    local pos = vim.fn.getmousepos()
    for _, watcher in pairs(watchers) do
        watcher(pos)
    end
end, vim.api.nvim_create_namespace("mouse"))

-- find(pos) gives the window and item under the mouse
-- redraw(win) runs for the windows the mouse leaves and enters
-- returns a function that gives the hovered window and item
function M.on_hover(name, find, redraw)
    local hovered_win, hovered_item
    watchers[name] = function(pos)
        local win, item = find(pos)
        if win == hovered_win and item == hovered_item then
            return
        end
        local previous_win = hovered_win
        hovered_win, hovered_item = win, item
        local function redraw_if_open(changed_win)
            if changed_win and vim.api.nvim_win_is_valid(changed_win) then
                redraw(changed_win)
            end
        end
        if previous_win ~= win then
            redraw_if_open(previous_win)
        end
        redraw_if_open(win)
    end
    return function()
        return hovered_win, hovered_item
    end
end

-- the window and line when the mouse is over a row of a list window that is_list accepts
-- below the last row getmousepos still gives the last line, so check that row is where the mouse is
local function row_under(pos, is_list)
    if
        pos.winid ~= 0
        and pos.line > 0
        and is_list(pos.winid)
        and vim.fn.screenpos(pos.winid, pos.line, 1).row == pos.screenrow
    then
        return pos.winid, pos.line
    end
end

-- hovering a row of a list window selects it, like the arrow keys
-- select(win, line) runs when the mouse moves onto a row, and select(win, nil) when it leaves the window
-- returns a function that gives the hovered window and line
function M.hover_selects_row(name, is_list, select)
    local hovered
    hovered = M.on_hover(name, function(pos)
        return row_under(pos, is_list)
    end, function(win)
        vim.schedule(function()
            if vim.api.nvim_win_is_valid(win) then
                local hovered_win, line = hovered()
                select(win, win == hovered_win and line or nil)
            end
        end)
    end)
    return hovered
end

return M
