-- the dashboard's cells: finding them on screen, the key under the mouse, the selection and moving it
local shared = require("plugins.snacks.shared")
local M = {}

local width, VERSION, WIDTH = shared.width, shared.VERSION, shared.WIDTH
local rows, cells = {}, {} -- every hand-drawn row and the grid of cell keys, from the last draw

local function has(line, text)
    return line:find(text, 1, true) ~= nil
end

-- after snacks draws, find each of our rows on screen (in order, since button borders repeat)
local function locate(buf)
    rows = vim.list_extend(vim.list_extend({}, shared.menu.rows), shared.lists.rows)
    cells = vim.list_extend(vim.list_extend({}, shared.menu.grid), shared.lists.grid)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local next_line = 1
    for _, row in ipairs(rows) do
        row.lnum = nil
        local text = row.text:gsub("%s+$", "")
        for lnum = next_line, #lines do
            local start = lines[lnum]:find(text, 1, true)
            if start then
                row.lnum, row.offset, row.shift = lnum, start - 1, width(lines[lnum]:sub(1, start - 1))
                next_line = lnum + 1
                break
            end
        end
    end
end

-- our row on this line, nil for snacks' own rows
local function row_at(lnum)
    for _, row in ipairs(rows) do
        if row.lnum == lnum then
            return row
        end
    end
end

-- the key if snacks set it up for this screen, otherwise nil
local function dashboard_key(buf, key)
    if not key then
        return nil
    end
    local map = vim.api.nvim_buf_call(buf, function()
        return vim.fn.maparg(key, "n", false, true)
    end)
    if map.buffer == 1 and map.desc == "Dashboard action" then
        return key
    end
end

-- the key under the mouse: one of our cells, the version number, or the key at the end of a snacks row
-- true as a second value when it's one of our cells
function M.key_at(buf, lnum, col)
    local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
    local row = row_at(lnum)
    if row then
        for _, cell in ipairs(row.cells) do
            if col - row.shift >= cell.left and col - row.shift <= cell.right then
                return cell.key, true
            end
        end
        return nil
    elseif has(line, VERSION) then
        local left = width(line:sub(1, line:find(VERSION, 1, true) - 1)) + 1
        return col >= left and col < left + #VERSION and dashboard_key(buf, "?") or nil
    end
    return dashboard_key(buf, line:match("%s(%S)%s*$"))
end

-- the selected cell: a purple border on a button, the sidebar's row highlight on a list entry (catppuccin.lua)
local SELECTED = vim.api.nvim_create_namespace("dashboard_selected")
function M.paint(buf)
    vim.api.nvim_buf_clear_namespace(buf, SELECTED, 0, -1)
    local win = vim.fn.bufwinid(buf)
    local first = rows[1]
    if not shared.selected and win ~= -1 and first and first.lnum then
        -- one of snacks' rows: the row highlight, but only across the dashboard instead of the whole window
        local lnum = vim.api.nvim_win_get_cursor(win)[1]
        local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
        local from = first.offset -- the dashboard's left edge: our rows start there, after spaces only
        local to = vim.fn.virtcol2col(win, lnum, first.shift + WIDTH)
        vim.api.nvim_buf_set_extmark(buf, SELECTED, lnum - 1, math.min(from, #line), {
            end_col = to > 0 and math.min(to + #vim.fn.strcharpart(line:sub(to), 0, 1) - 1, #line) or #line,
            hl_group = "DashboardListSelected",
            priority = 5000,
        })
    end
    for _, row in ipairs(rows) do
        for _, cell in ipairs(shared.selected and row.lnum and row.cells or {}) do
            if cell.key == shared.selected then
                local hl = cell.paint == "fill" and "DashboardListSelected" or "DashboardButtonSelected"
                local ranges = { { cell.from, cell.to, hl } }
                if cell.paint == "sides" then -- purple sides, and the text inside bold in its own colors
                    local side = #"│"
                    ranges = {
                        { cell.from, cell.from + side, hl },
                        { cell.from + side, cell.to - side, "DashboardButtonText" },
                        { cell.to - side, cell.to, hl },
                    }
                end
                for _, range in ipairs(ranges) do
                    vim.api.nvim_buf_set_extmark(buf, SELECTED, row.lnum - 1, row.offset + range[1], {
                        end_col = row.offset + range[2],
                        hl_group = range[3],
                        priority = 5000, -- over snacks' own colors
                    })
                end
            end
        end
    end
end

-- a cell is selected, or one of snacks' rows is, never both
function M.select(buf, key)
    shared.selected = key
    M.paint(buf)
end

-- MOVING THE SELECTION
-- the selected cell's row and column in the grid
local function find_selected()
    for r, row in ipairs(cells) do
        for c = 1, 2 do
            if shared.selected and row[c] == shared.selected then
                return r, c
            end
        end
    end
end

-- the header's line, the one with the version number
local function header_line(lines)
    for lnum, line in ipairs(lines) do
        if has(line, VERSION) then
            return lnum
        end
    end
end

-- the last line of our rows
local function grid_end()
    local last = 0
    for _, row in ipairs(rows) do
        last = math.max(last, row.lnum or 0)
    end
    return last
end

-- the arrow keys and hjkl move over the grid, then on to the header above or GIT STATUS below
local function move(buf, direction)
    local r, c = find_selected()
    local win = vim.fn.bufwinid(buf)
    local cursor_line = vim.api.nvim_win_get_cursor(win)[1]
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local header, last = header_line(lines), grid_end()
    local function snacks_row(from, to) -- the first of snacks' rows with a key, from one line toward another
        for lnum = from, to, from <= to and 1 or -1 do
            if lnum ~= header and not row_at(lnum) and M.key_at(buf, lnum, math.huge) then
                return lnum
            end
        end
    end
    local function go_to_line(lnum)
        M.select(buf, nil)
        vim.api.nvim_win_set_cursor(win, { lnum, 0 })
    end

    if not r then -- on the header or a snacks row
        if direction == "down" and cursor_line == header then
            return M.select(buf, cells[1][1])
        elseif direction == "up" and cursor_line > last and not snacks_row(cursor_line - 1, last + 1) then
            return M.select(buf, cells[#cells][1]) -- from GIT STATUS up into the lists
        end
        return vim.cmd("normal! " .. ({ up = "k", down = "j", left = "h", right = "l" })[direction])
    end

    local function in_row(row) -- the same column, or the other one when this row has nothing there
        return row and (row[c] or row[3 - c])
    end
    if direction == "left" or direction == "right" then
        local other = cells[r][direction == "left" and 1 or 2]
        return other and M.select(buf, other)
    elseif direction == "up" then
        if r > 1 then
            return M.select(buf, in_row(cells[r - 1]))
        end
        return header and go_to_line(header)
    end
    if r < #cells then
        return M.select(buf, in_row(cells[r + 1]))
    end
    local row = snacks_row(last + 1, #lines)
    return row and go_to_line(row)
end

-- after each time snacks draws the screen: find our rows, set the cells' keys, Enter and the arrow keys
function M.setup_cells(buf)
    locate(buf)
    -- remove last draw's keys, a list may be shorter now
    for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
        if map.desc == "Dashboard cell" then
            vim.keymap.del("n", map.lhs, { buffer = buf })
        end
    end
    for key, action in pairs(vim.tbl_extend("force", shared.menu.actions, shared.lists.actions)) do
        vim.keymap.set("n", key, function()
            shared.run(action)
        end, { buffer = buf, nowait = true, desc = "Dashboard cell" })
    end
    local snacks_enter = vim.api.nvim_buf_call(buf, function()
        return vim.fn.maparg("<CR>", "n", false, true).callback
    end)
    vim.keymap.set("n", "<CR>", function()
        if shared.selected then
            vim.api.nvim_feedkeys(shared.selected, "m", false)
        elseif snacks_enter then
            snacks_enter()
        end
    end, { buffer = buf, nowait = true, desc = "Open selected item" })
    local moves =
        { up = { "k", "<Up>" }, down = { "j", "<Down>" }, left = { "h", "<Left>" }, right = { "l", "<Right>" } }
    for direction, keys in pairs(moves) do
        for _, key in ipairs(keys) do
            vim.keymap.set("n", key, function()
                move(buf, direction)
            end, { buffer = buf, nowait = true, desc = "Move the selection " .. direction })
        end
    end
    M.select(buf, shared.selected)
end

return M
