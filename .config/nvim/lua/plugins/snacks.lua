local WIDTH = 64 -- the dashboard's width, room for two columns
local COLUMN = (WIDTH - 4) / 2 -- each column's width, after a 2 space indent and a 2 space gap
local v = vim.version()
local VERSION = ("v%d.%d.%d"):format(v.major, v.minor, v.patch) -- clicking it or ? opens :help news

-- ACTIONS buttons and RECENT FILES / PROJECTS are drawn as plain text in two columns,
-- so their keys, clicks, hover and arrow keys are handled here: each one is a cell on a grid
-- (the header and GIT STATUS stay snacks' own items, with snacks' cursor and row highlight)
local layout = { menu = {}, lists = {} } -- rows of cells, rebuilt each time snacks draws the screen
local selected = "n" -- key of the selected cell, nil while the selection is on one of snacks' rows

local function run(action)
    if type(action) == "function" then
        action()
    else
        vim.cmd((action:gsub("^:", "")))
    end
end

local function width(text)
    return vim.fn.strdisplaywidth(text)
end

local function fit(text, max) -- shortened with … when too wide
    return width(text) > max and vim.fn.strcharpart(text, 0, max - 1) .. "…" or text
end

-- a line of text built piece by piece, remembering where each cell starts and ends
local Row = {}
Row.__index = Row
local function new_row()
    return setmetatable({ chunks = {}, bytes = 0, cols = 0, cells = {} }, Row)
end
function Row:add(text, hl)
    table.insert(self.chunks, { text, hl = hl })
    self.bytes, self.cols = self.bytes + #text, self.cols + width(text)
    return self
end
-- paint is how the cell looks when selected: "edge" and "sides" for button borders, "fill" for list rows
function Row:cell(key, paint, build)
    local from, cols = self.bytes, self.cols
    build(self)
    if key then
        table.insert(
            self.cells,
            { key = key, paint = paint, from = from, to = self.bytes, left = cols + 1, right = self.cols }
        )
    end
    return self
end
function Row:pad_to(cols)
    return self:add((" "):rep(math.max(cols - self.cols, 0)))
end
function Row:item() -- for snacks
    self.text = table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
    end, self.chunks))
    return { text = self.chunks }
end

-- ACTIONS ─────── with two columns of outlined buttons, the selected one with a purple border
local MENU = {
    { icon = "\u{ea7f} ", key = "n", desc = "New File", action = ":ene | startinsert" },
    {
        icon = "\u{eb51} ",
        key = "c",
        desc = "Neovim Config",
        action = function() -- search the config's files, - in one opens oil there to look around
            require("telescope.builtin").find_files({ cwd = vim.fn.stdpath("config"), prompt_title = "Neovim Config" })
        end,
    },
    { icon = "\u{ea7b} ", key = "f", desc = "Find File", action = ":Telescope find_files" },
    { icon = "\u{eb29} ", key = "p", desc = "Plugins", action = ":Lazy" },
    { icon = "\u{ea6d} ", key = "g", desc = "Find Text", action = ":Telescope live_grep" },
    { icon = "\u{ea85} ", key = "s", desc = "Restore Session", action = ":lua require('persistence').load()" },
}

local function heading(icon, title)
    return {
        icon = icon,
        title = { -- the line runs to the right edge
            { title, hl = "title" },
            { " " .. ("─"):rep(WIDTH - width(icon .. title) - 1), hl = "DashboardDivider" },
        },
    }
end

local function menu()
    layout.menu, layout.menu_grid, layout.actions = {}, {}, layout.actions or {}
    local updates = #require("lazy.manage.checker").updated
    local inner, border = COLUMN - 2, "DashboardButtonBorder"
    layout.actions.q = ":qa" -- no Quit button, but q still quits from here (asks first about unsaved files)
    local section = heading("✦ ", "ACTIONS")
    section.padding = 1
    for i = 1, #MENU, 2 do
        local top, mid, bottom = new_row(), new_row(), new_row()
        for n, item in ipairs({ MENU[i], MENU[i + 1] }) do
            local left = n == 1 and 2 or 4 + COLUMN -- where the button starts
            top:pad_to(left):cell(item.key, "edge", function(row)
                row:add("╭" .. ("─"):rep(inner) .. "╮", border)
            end)
            bottom:pad_to(left):cell(item.key, "edge", function(row)
                row:add("╰" .. ("─"):rep(inner) .. "╯", border)
            end)
            mid:pad_to(left):cell(item.key, "sides", function(row)
                row:add("│", border):add("  "):add(item.icon, "icon"):add(" "):add(item.desc, "desc")
                if item.key == "p" and updates > 0 then -- "· 3 updates" beside Plugins, orange like the status line
                    row:add(" · " .. updates .. " updates", "DashboardUpdates")
                end
                row:pad_to(left + inner - 2):add(item.key, "key"):add("  "):add("│", border)
            end)
            layout.actions[item.key] = item.action
        end
        for _, row in ipairs({ top, mid, bottom }) do
            table.insert(layout.menu, row)
            table.insert(section, row:item())
        end
        table.insert(layout.menu_grid, { MENU[i].key, MENU[i + 1] and MENU[i + 1].key })
    end
    return section
end

-- RECENT FILES and PROJECTS side by side, each entry's name with its folder dimmed below
-- the lists and their actions come from snacks, keys 1 to 5 for files and 6 to 0 for projects
local function lists()
    layout.lists, layout.lists_grid, layout.actions = {}, {}, layout.actions or {}
    local function items(gen)
        return type(gen) == "function" and gen() or gen
    end
    local files = items(Snacks.dashboard.sections.recent_files({ cwd = true, limit = 5 }))
    local projects = items(Snacks.dashboard.sections.projects({ limit = 5 }))
    local fake_dashboard = { -- a project's action opens its session through the dashboard it gets
        action = function(_, action)
            run(action)
        end,
    }

    local head = new_row():pad_to(2):cell("r", "fill", function(row) -- r or clicking it searches all recent files
        row:add("\u{ea82} ", "icon"):add("RECENT FILES", "title"):pad_to(2 + COLUMN - 2):add("r", "key")
    end)
    head:pad_to(2 + COLUMN):add("│", "DashboardDivider") -- the line between the two lists
    head:pad_to(4 + COLUMN):cell("o", "fill", function(row) -- o or clicking it searches all projects
        row:add("\u{ea83} ", "icon"):add("PROJECTS", "title"):pad_to(WIDTH - 2):add("o", "key")
    end)
    head:pad_to(WIDTH)
    layout.actions.r = ":Telescope oldfiles"
    layout.actions.o = function()
        require("util.projects").pick() -- recent ones and everything in ~/Dev
    end
    local section = { padding = 1, head:item() }
    table.insert(layout.lists, head)
    table.insert(layout.lists_grid, { "r", "o" })

    local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }
    for i = 1, math.max(#files, #projects) do
        local name, folder = new_row(), new_row()
        local grid_row = {}
        for n, entry in ipairs({ files[i] or false, projects[i] or false }) do
            local left = n == 1 and 2 or 4 + COLUMN
            if n == 2 then
                name:pad_to(2 + COLUMN):add("│", "DashboardDivider")
                folder:pad_to(2 + COLUMN):add("│", "DashboardDivider")
            end
            if entry then
                local key = keys[(n - 1) * 5 + i]
                local path = n == 1 and vim.fn.fnamemodify(entry.file, ":~:.:h") or vim.fn.fnamemodify(entry.file, ":~")
                path = path == "." and "" or path
                name:pad_to(left):cell(key, "fill", function(row)
                    row:add(key, "key")
                        :add("  ")
                        :add("● ", "special")
                        :add(fit(vim.fn.fnamemodify(entry.file, ":t"), COLUMN - 5), "file")
                    row:pad_to(left + COLUMN)
                end)
                folder:pad_to(left):cell(key, "fill", function(row)
                    row:add("     "):add(fit(path, COLUMN - 5), "dir"):pad_to(left + COLUMN)
                end)
                layout.actions[key] = n == 1 and entry.action
                    or function()
                        entry.action(fake_dashboard)
                    end
                grid_row[n] = key
            end
        end
        for _, row in ipairs({ name, folder }) do
            row:pad_to(WIDTH)
            table.insert(layout.lists, row)
            table.insert(section, row:item())
        end
        table.insert(layout.lists_grid, grid_row)
    end
    return section
end

local function all_rows()
    return vim.list_extend(vim.list_extend({}, layout.menu), layout.lists)
end

local function grid()
    return vim.list_extend(vim.list_extend({}, layout.menu_grid or {}), layout.lists_grid or {})
end

local function has(line, text)
    return line:find(text, 1, true) ~= nil
end

-- after snacks draws, find each of our rows on screen (in order, since button borders repeat)
local function locate(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local next_line = 1
    for _, row in ipairs(all_rows()) do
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

local function is_ours(lnum)
    for _, row in ipairs(all_rows()) do
        if row.lnum == lnum then
            return row
        end
    end
end

local function dashboard_key(buf, key)
    return key
            and vim.api.nvim_buf_call(buf, function()
                local map = vim.fn.maparg(key, "n", false, true)
                return map.buffer == 1 and map.desc == "Dashboard action" -- a key set for this screen
            end)
            and key
        or nil
end

-- the key under the mouse: one of our cells, the version number, or the key at the end of a snacks row
local function key_at(buf, lnum, col)
    local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
    local row = is_ours(lnum)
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
local function paint(buf)
    vim.api.nvim_buf_clear_namespace(buf, SELECTED, 0, -1)
    local win = vim.fn.bufwinid(buf)
    local first = all_rows()[1]
    if not selected and win ~= -1 and first and first.lnum then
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
    for _, row in ipairs(all_rows()) do
        for _, cell in ipairs(selected and row.lnum and row.cells or {}) do
            if cell.key == selected then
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
local function select_cell(buf, key)
    selected = key
    paint(buf)
end

-- clicking a cell or a line presses its key
local function click_item()
    local pos = vim.fn.getmousepos()
    local key = pos.winid == vim.api.nvim_get_current_win() and pos.line > 0 and key_at(0, pos.line, pos.wincol)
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
        local key, is_cell = key_at(buf, pos.line, pos.wincol)
        if is_cell then
            return pos.winid, "cell " .. key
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
                select_cell(buf, item:match("cell (.)"))
            else
                select_cell(buf, nil)
                vim.api.nvim_win_set_cursor(win, { item, 0 }) -- snacks then moves it onto the item's text
            end
        end)
    end)
end

-- the arrow keys and hjkl move over the grid, then on to the header above or GIT STATUS below
local function move(buf, direction)
    local cells = grid()
    local r, c
    for i, row in ipairs(cells) do
        for n = 1, 2 do
            if selected and row[n] == selected then
                r, c = i, n
            end
        end
    end
    local win = vim.fn.bufwinid(buf)
    local cursor = vim.api.nvim_win_get_cursor(win)[1]
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local header, grid_end = nil, 0
    for lnum, line in ipairs(lines) do
        header = header or (has(line, VERSION) and lnum or nil)
    end
    for _, row in ipairs(all_rows()) do
        grid_end = math.max(grid_end, row.lnum or 0)
    end
    local function snacks_row(from, to) -- the first of snacks' rows with a key, from one line toward another
        for lnum = from, to, from <= to and 1 or -1 do
            if lnum ~= header and not is_ours(lnum) and key_at(buf, lnum, math.huge) then
                return lnum
            end
        end
    end
    local function go_to_line(lnum)
        select_cell(buf, nil)
        vim.api.nvim_win_set_cursor(win, { lnum, 0 })
    end

    if not r then -- on the header or a snacks row
        if direction == "down" and cursor == header then
            return select_cell(buf, cells[1][1])
        elseif direction == "up" and cursor > grid_end and not snacks_row(cursor - 1, grid_end + 1) then
            return select_cell(buf, cells[#cells][1]) -- from GIT STATUS up into the lists
        end
        return vim.cmd("normal! " .. ({ up = "k", down = "j", left = "h", right = "l" })[direction])
    end

    local function in_row(row) -- the same column, or the other one when this row has nothing there
        return row and (row[c] or row[3 - c])
    end
    if direction == "left" or direction == "right" then
        local other = cells[r][direction == "left" and 1 or 2]
        return other and select_cell(buf, other)
    elseif direction == "up" then
        if r > 1 then
            return select_cell(buf, in_row(cells[r - 1]))
        end
        return header and go_to_line(header)
    end
    if r < #cells then
        return select_cell(buf, in_row(cells[r + 1]))
    end
    local row = snacks_row(grid_end + 1, #lines)
    return row and go_to_line(row)
end

-- after each time snacks draws the screen: find our rows, set the cells' keys, Enter and the arrow keys
local function setup_cells(buf)
    locate(buf)
    for key, action in pairs(layout.actions or {}) do
        vim.keymap.set("n", key, function()
            run(action)
        end, { buffer = buf, nowait = true, desc = "Dashboard action" })
    end
    local snacks_enter = vim.api.nvim_buf_call(buf, function()
        return vim.fn.maparg("<CR>", "n", false, true).callback
    end)
    vim.keymap.set("n", "<CR>", function()
        if selected then
            vim.api.nvim_feedkeys(selected, "m", false)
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
    select_cell(buf, selected)
end

-- no text cursor on the dashboard, the selection shows where you are (same as the sidebar)
local HIDDEN_CURSOR = "n-v-sm:NeoTreeHiddenCursor"
local function hide_cursor_on(buf)
    vim.opt.guicursor:append(HIDDEN_CURSOR)
    local group = vim.api.nvim_create_augroup("dashboard_cursor", {})
    vim.api.nvim_create_autocmd("BufEnter", {
        group = group,
        buffer = buf,
        callback = function()
            vim.opt.guicursor:append(HIDDEN_CURSOR)
        end,
    })
    vim.api.nvim_create_autocmd("BufLeave", {
        group = group,
        buffer = buf,
        callback = function()
            vim.opt.guicursor:remove(HIDDEN_CURSOR)
        end,
    })
end

-- GIT STATUS [branch ↑ahead ↓behind]: the totals, then changed files with their + and - counts, then new files
-- built from git's numbers instead of a terminal box, so the colors and order are ours
-- each file opens its diff (:GitChanges in codediff.lua), d on the title reviews them all
local function git_status()
    local root = Snacks.git.get_root()
    if not root then
        return nil
    end
    local function git(...)
        return vim.fn.systemlist({ "git", "-C", root, ... })
    end
    local function short(path)
        return #path > 40 and vim.fn.pathshorten(path) or path
    end
    local function open(path, show_diff)
        return function()
            vim.cmd.edit(vim.fn.fnameescape(root .. "/" .. path))
            if show_diff then
                vim.cmd("GitChanges")
            end
        end
    end

    local entries, added, removed = {}, 0, 0 -- each entry is a path, its counts and what opening it does
    local changed = git("diff", "--numstat", "--no-renames", "HEAD")
    for i, line in ipairs(changed) do
        local plus, minus, path = line:match("^(%S+)\t(%S+)\t(.+)$")
        if path then
            added, removed = added + (tonumber(plus) or 0), removed + (tonumber(minus) or 0)
            if i <= 5 then
                local counts = plus == "-" and { { "  binary", hl = "dir" } } -- git gives no counts for images
                    or { { "  +" .. plus, hl = "Added" }, { " -" .. minus, hl = "Removed" } }
                table.insert(entries, { short(path), counts, open(path, true) })
            end
        end
    end
    local new_files = git("ls-files", "--others", "--exclude-standard")
    for i = 1, math.min(3, #new_files) do
        table.insert(entries, { short(new_files[i]), { { "  new", hl = "Added" } }, open(new_files[i], false) })
    end

    -- pad the paths so the counts line up in one column
    local width = 0
    for _, entry in ipairs(entries) do
        width = math.max(width, #entry[1])
    end
    local rows = {}
    for _, entry in ipairs(entries) do
        local path = { entry[1] .. (" "):rep(width - #entry[1]), hl = "file" }
        -- desc instead of text, so the row gets a number key on the right like RECENT FILES
        table.insert(rows, { desc = { path, unpack(entry[2]) }, action = entry[3], autokey = true })
    end

    if #rows == 0 then
        table.insert(rows, { text = { { "Nothing to commit", hl = "dir" } } })
    elseif #changed > 0 then -- the totals first and in bold, so they stand out from each file's counts
        table.insert(rows, 1, {
            text = {
                { #changed .. " files changed, ", hl = "DashboardGitTotal" },
                { added .. " insertions(+)", hl = "DashboardGitAdded" },
                { ", ", hl = "DashboardGitTotal" },
                { removed .. " deletions(-)", hl = "DashboardGitRemoved" },
            },
        })
    end

    -- commits not pushed and not pulled yet, only for a branch that tracks a remote
    local branch = git("branch", "--show-current")[1] or ""
    local behind, ahead = (git("rev-list", "--left-right", "--count", "@{upstream}...HEAD")[1] or ""):match(
        "(%d+)%s+(%d+)"
    )
    if ahead and ahead ~= "0" then
        branch = branch .. " ↑" .. ahead
    end
    if behind and behind ~= "0" then
        branch = branch .. " ↓" .. behind
    end

    local section = {
        icon = "\u{e725} ",
        title = "GIT STATUS [" .. branch .. "]",
        key = "d", -- d or clicking the title reviews every change
        action = ":CodeDiff",
        indent = 2, -- rows indent like RECENT FILES
        padding = 1,
    }
    return vim.list_extend(section, rows)
end

-- the NEOVIM logo, one rainbow color per row (DashboardRainbow1 to 7 in catppuccin.lua)
local LOGO = {
    " ▄▄    ▄ ▄▄▄▄▄▄▄ ▄▄▄▄▄▄▄ ▄▄   ▄▄ ▄▄▄ ▄▄   ▄▄ ",
    "█  █  █ █       █       █  █ █  █   █  █▄█  █",
    "█   █▄█ █    ▄▄▄█   ▄   █  █▄█  █   █       █",
    "█       █   █▄▄▄█  █ █  █       █   █       █",
    "█  ▄    █    ▄▄▄█  █▄█  █       █   █       █",
    "█ █ █   █   █▄▄▄█       ██     ██   █ ██▄██ █",
    "█▄█  █▄▄█▄▄▄▄▄▄▄█▄▄▄▄▄▄▄█ █▄▄▄█ █▄▄▄█▄█   █▄█",
}

-- a short line with one rainbow color per piece, for each side of the header
local function rainbow_line()
    local pieces = {}
    for i = 1, #LOGO do
        table.insert(pieces, { "━", hl = "DashboardRainbow" .. i })
    end
    return pieces
end

-- the logo, then ━━━━━━━  v0.12.7  ·  ⚡ 19/27 plugins loaded in 32ms  ━━━━━━━
local function rainbow_logo()
    local rows = {}
    for i, line in ipairs(LOGO) do
        table.insert(rows, { text = { { line, hl = "DashboardRainbow" .. i } }, align = "center" })
    end
    rows[#rows].padding = 1

    local startup = Snacks.dashboard.sections.startup().text -- snacks' numbers: { words, loaded/count, words, time }
    local text = rainbow_line()
    vim.list_extend(text, {
        { "  " .. VERSION, hl = "DashboardRainbow7" },
        { " · ", hl = "dir" },
        { "\u{f0e7} ", hl = "DashboardStartupIcon" },
        { startup[2][1], hl = "DashboardStartupCount" },
        { " plugins loaded in ", hl = "DashboardStartupText" },
        { startup[4][1] .. "  ", hl = "DashboardStartupTime" },
    })
    vim.list_extend(text, rainbow_line())
    table.insert(rows, {
        text = text,
        align = "center",
        padding = 2, -- space below the header
        key = "?",
        action = function()
            vim.cmd("tab help news") -- its own tab page, so closing it shows the dashboard again
            vim.keymap.set("n", "q", "<Cmd>quit<CR>", { buffer = true, desc = "Back to the home screen" })
        end,
    })
    return rows
end

-- a thin line across the dashboard between sections
local function divider()
    return { text = { { ("─"):rep(WIDTH), hl = "DashboardDivider" } }, padding = 1 }
end

return {
    -- the start screen for `nvim` with no file, only the dashboard part of snacks is turned on
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = {
        {
            "<leader>h",
            function()
                if vim.bo.filetype == "snacks_dashboard" then
                    return -- already there, and opening a second one on top errors
                end
                Snacks.dashboard.open({ win = vim.api.nvim_get_current_win() }) -- in this window, not a popup
            end,
            desc = "Home screen",
        },
    },
    init = function()
        local group = vim.api.nvim_create_augroup("dashboard_cells", {})
        vim.api.nvim_create_autocmd("User", {
            pattern = "SnacksDashboardOpened",
            group = group,
            callback = function()
                local buf = vim.api.nvim_get_current_buf()
                vim.keymap.set("n", "<LeftRelease>", click_item, { buffer = buf, desc = "Open clicked item" })
                hide_cursor_on(buf)
                selected = "n" -- start on New File
                local last = vim.api.nvim_win_get_cursor(0)
                vim.api.nvim_create_autocmd("CursorMoved", { -- moving onto a snacks row ends the cell selection
                    buffer = buf,
                    callback = function()
                        local now = vim.api.nvim_win_get_cursor(0)
                        if selected and now[1] ~= last[1] then
                            select_cell(buf, nil)
                        else
                            vim.schedule(function() -- after snacks moves the cursor onto the row's item
                                if vim.api.nvim_buf_is_valid(buf) then
                                    paint(buf)
                                end
                            end)
                        end
                        last = now
                    end,
                })
                setup_cells(buf)
            end,
        })
        vim.api.nvim_create_autocmd("User", {
            pattern = "SnacksDashboardUpdatePost", -- snacks drew the screen again, for example after a resize
            group = group,
            callback = function()
                for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                    if vim.bo[buf].filetype == "snacks_dashboard" then
                        setup_cells(buf)
                    end
                end
            end,
        })
    end,
    config = function(_, opts)
        require("snacks").setup(opts)
        hover_selects()
    end,
    opts = {
        dashboard = {
            enabled = true,
            width = WIDTH,
            autokeys = "abeimtuvwxyz", -- keys for GIT STATUS rows, skipping the cells' keys and hjkl
            sections = {
                rainbow_logo,
                menu,
                divider,
                lists,
                divider,
                git_status,
            },
        },
    },
}
