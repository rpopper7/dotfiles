-- the dashboard's sections for snacks, and its mouse, cursor and selection handling
local cursor = require("util.cursor")
local grid = require("plugins.snacks.grid")
local sections = require("plugins.snacks.sections")
local shared = require("plugins.snacks.shared")
local M = {}

M.WIDTH = shared.WIDTH
M.sections = {
    sections.header,
    sections.menu,
    sections.divider,
    sections.lists,
    sections.divider,
    require("plugins.snacks.git_status"),
}

-- clicking a cell or a line presses its key
local function click_item()
    local pos = vim.fn.getmousepos()
    local key = pos.winid == vim.api.nvim_get_current_win() and pos.line > 0 and grid.key_at(0, pos.line, pos.wincol)
    if key then
        vim.api.nvim_feedkeys(key, "m", false)
    end
end

-- hovering selects a cell or a snacks row, like the arrow keys
local function hover_selects()
    local hovered
    hovered = require("util.mouse").on_hover("dashboard_hover", function(pos)
        local buf = pos.winid ~= 0 and vim.api.nvim_win_get_buf(pos.winid)
        if not (buf and vim.bo[buf].filetype == "snacks_dashboard" and pos.line > 0) then
            return nil
        end
        local key, is_cell = grid.key_at(buf, pos.line, pos.wincol)
        if is_cell then
            return pos.winid, key -- a cell's key is text, a snacks row is a line number
        elseif key then
            return pos.winid, pos.line
        end
    end, function(win)
        vim.schedule(function()
            local hovered_win, item = hovered()
            if win ~= hovered_win or not vim.api.nvim_win_is_valid(win) then
                return
            end
            local buf = vim.api.nvim_win_get_buf(win)
            if type(item) == "string" then
                grid.select(buf, item)
            else
                grid.select(buf, nil)
                vim.api.nvim_win_set_cursor(win, { item, 0 }) -- snacks then moves it onto the item's text
            end
        end)
    end)
end

-- no text cursor on the dashboard, the selection shows where you are (same as the sidebar)
local function hide_cursor_on(buf)
    cursor.hide(true)
    vim.api.nvim_create_autocmd({ "BufEnter", "BufLeave" }, {
        group = vim.api.nvim_create_augroup("dashboard_cursor", {}),
        buf = buf,
        callback = function(args)
            cursor.hide(args.event == "BufEnter")
        end,
    })
end

-- moving onto a snacks row ends the cell selection
local function follow_cursor(buf)
    local last = vim.api.nvim_win_get_cursor(0)
    vim.api.nvim_create_autocmd("CursorMoved", {
        buf = buf,
        callback = function()
            local now = vim.api.nvim_win_get_cursor(0)
            if shared.selected and now[1] ~= last[1] then
                grid.select(buf, nil)
            else
                vim.schedule(function() -- after snacks moves the cursor onto the row's item
                    if vim.api.nvim_buf_is_valid(buf) then
                        grid.paint(buf)
                    end
                end)
            end
            last = now
        end,
    })
end

local function on_open()
    local buf = vim.api.nvim_get_current_buf()
    -- a click acts when you let go, so pressing doesn't move the cursor and highlight the row under it
    vim.keymap.set("n", "<LeftMouse>", "<Nop>", { buf = buf, desc = "Wait for the click to let go" })
    vim.keymap.set("n", "<LeftRelease>", click_item, { buf = buf, desc = "Open clicked item" })
    -- the home screen fits the window, so the mouse wheel and trackpad don't scroll it
    for _, direction in ipairs({ "Up", "Down", "Left", "Right" }) do
        vim.keymap.set("n", "<ScrollWheel" .. direction .. ">", "<Nop>", { buf = buf, desc = "No scrolling" })
    end
    hide_cursor_on(buf)
    shared.selected = "n" -- start on New File
    follow_cursor(buf)
    grid.setup_cells(buf)
end

-- snacks drew the screen again, for example after a resize
local function on_redraw()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].filetype == "snacks_dashboard" then
            grid.setup_cells(buf)
        end
    end
end

function M.setup()
    local group = vim.api.nvim_create_augroup("dashboard_cells", {})
    vim.api.nvim_create_autocmd("User", { pattern = "SnacksDashboardOpened", group = group, callback = on_open })
    vim.api.nvim_create_autocmd("User", { pattern = "SnacksDashboardUpdatePost", group = group, callback = on_redraw })
    hover_selects()
end

return M
