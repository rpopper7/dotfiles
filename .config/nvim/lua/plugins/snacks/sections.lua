-- the dashboard's hand-drawn sections: the NEOVIM header, ACTIONS buttons, RECENT FILES and PROJECTS
local shared = require("plugins.snacks.shared")
local M = {}

local WIDTH, COLUMN, width = shared.WIDTH, shared.COLUMN, shared.width

-- shortened with … when too wide
local function fit(text, max)
    return width(text) > max and vim.fn.strcharpart(text, 0, max - 1) .. "…" or text
end

-- ROW
-- a line of text built piece by piece, remembering where each cell starts and ends
local Row = {}
Row.__index = Row

function Row.new()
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

-- the row as a snacks item, keeping its plain text to find it on screen later
function Row:item()
    self.text = table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
    end, self.chunks))
    return { text = self.chunks }
end

-- HEADER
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
function M.header()
    local rows = {}
    for i, line in ipairs(LOGO) do
        table.insert(rows, { text = { { line, hl = "DashboardRainbow" .. i } }, align = "center" })
    end
    rows[#rows].padding = 1

    local startup = require("snacks").dashboard.sections.startup().text -- snacks' numbers: { words, loaded/count, words, time }
    local text = rainbow_line()
    vim.list_extend(text, {
        { "  " .. shared.VERSION, hl = "DashboardRainbow7" },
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

-- a section title with a line running to the right edge
local function heading(icon, title)
    return {
        icon = icon,
        title = {
            { title, hl = "title" },
            { " " .. ("─"):rep(WIDTH - width(icon .. title) - 1), hl = "DashboardDivider" },
        },
    }
end

function M.menu()
    local part = { rows = {}, grid = {}, actions = {} }
    shared.menu = part
    part.actions.q = ":qa" -- no Quit button, but q still quits from here (asks first about unsaved files)
    local updates = #require("lazy.manage.checker").updated
    local inner, border = COLUMN - 2, "DashboardButtonBorder"
    local section = heading("\u{f0ae2} ", "ACTIONS")
    section.padding = 1
    for i = 1, #MENU, 2 do
        local top, mid, bottom = Row.new(), Row.new(), Row.new()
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
            part.actions[item.key] = item.action
        end
        for _, row in ipairs({ top, mid, bottom }) do
            table.insert(part.rows, row)
            table.insert(section, row:item())
        end
        table.insert(part.grid, { MENU[i].key, MENU[i + 1] and MENU[i + 1].key })
    end
    return section
end

-- RECENT FILES and PROJECTS side by side, each entry's name with its folder dimmed below
-- the lists and their actions come from snacks, keys 1 to 5 for files and 6 to 0 for projects
function M.lists()
    local part = { rows = {}, grid = {}, actions = {} }
    shared.lists = part
    local function items(gen)
        return type(gen) == "function" and gen() or gen
    end
    local snacks = require("snacks")
    local files = items(snacks.dashboard.sections.recent_files({ cwd = true, limit = 5 }))
    local projects = items(snacks.dashboard.sections.projects({ limit = 5 }))
    local fake_dashboard = { -- a project's action opens its session through the dashboard it gets
        action = function(_, action)
            shared.run(action)
        end,
    }

    local head = Row.new():pad_to(2):cell("r", "fill", function(row) -- r or clicking it searches all recent files
        row:add("\u{ea82} ", "icon"):add("RECENT FILES", "title"):pad_to(2 + COLUMN - 2):add("r", "key")
    end)
    head:pad_to(2 + COLUMN):add("│", "DashboardDivider") -- the line between the two lists
    head:pad_to(4 + COLUMN):cell("o", "fill", function(row) -- o or clicking it searches all projects
        row:add("\u{ea83} ", "icon"):add("PROJECTS", "title"):pad_to(WIDTH - 2):add("o", "key")
    end)
    head:pad_to(WIDTH)
    part.actions.r = ":Telescope oldfiles"
    part.actions.o = function()
        require("ui.projects").pick() -- recent ones and everything in ~/Dev
    end
    local section = { padding = 1, head:item() }
    table.insert(part.rows, head)
    table.insert(part.grid, { "r", "o" })

    local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }
    for i = 1, math.max(#files, #projects) do
        local name, folder = Row.new(), Row.new()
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
                part.actions[key] = n == 1 and entry.action
                    or function()
                        entry.action(fake_dashboard)
                    end
                grid_row[n] = key
            end
        end
        for _, row in ipairs({ name, folder }) do
            row:pad_to(WIDTH)
            table.insert(part.rows, row)
            table.insert(section, row:item())
        end
        table.insert(part.grid, grid_row)
    end
    return section
end

-- a thin line across the dashboard between sections
function M.divider()
    return { text = { { ("─"):rep(WIDTH), hl = "DashboardDivider" } }, padding = 1 }
end

return M
