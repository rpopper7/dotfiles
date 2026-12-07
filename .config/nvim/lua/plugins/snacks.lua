-- the key snacks shows at the end of a clickable line, nil for the logo and headings
local function key_on_line(buf, lnum)
    local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
    local key = line:match("%s(%S)%s*$")
    if not key then
        return nil
    end
    local is_item = vim.api.nvim_buf_call(buf, function()
        local map = vim.fn.maparg(key, "n", false, true)
        return map.buffer == 1 and map.desc == "Dashboard action" -- snacks' own key for that line
    end)
    return is_item and key or nil
end

-- clicking a line presses its key
local function click_item()
    local pos = vim.fn.getmousepos()
    local key = pos.winid == vim.api.nvim_get_current_win() and pos.line > 0 and key_on_line(0, pos.line)
    if key then
        vim.api.nvim_feedkeys(key, "m", false)
    end
end

-- the mouse moves the selected row, so hovering and the arrow keys select the same line like in the sidebar
local function hover_selects_row()
    local hovered
    hovered = require("util.mouse").on_hover("dashboard_hover", function(pos)
        local buf = pos.winid ~= 0 and vim.api.nvim_win_get_buf(pos.winid)
        if buf and vim.bo[buf].filetype == "snacks_dashboard" and pos.line > 0 and key_on_line(buf, pos.line) then
            return pos.winid, pos.line
        end
    end, function(win)
        vim.schedule(function()
            local hovered_win, line = hovered()
            if win == hovered_win and vim.api.nvim_win_is_valid(win) then
                vim.api.nvim_win_set_cursor(win, { line, 0 }) -- snacks then moves it onto the item's text
            end
        end)
    end)
end

-- no text cursor on the dashboard, the selected row shows where you are (same as the sidebar)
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

-- GIT STATUS [branch ↑ahead ↓behind]: changed files with their + and - counts, new files, then a summary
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
    elseif #changed > 0 then
        table.insert(rows, {
            text = {
                { #changed .. " files changed, ", hl = "dir" },
                { added .. " insertions(+)", hl = "Added" },
                { ", ", hl = "dir" },
                { removed .. " deletions(-)", hl = "Removed" },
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

local function rainbow_logo()
    local rows = {}
    for i, line in ipairs(LOGO) do
        table.insert(rows, { text = { { line, hl = "DashboardRainbow" .. i } }, align = "center" })
    end
    rows[#rows].padding = 2 -- space below the logo
    return rows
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
        vim.api.nvim_create_autocmd("User", {
            pattern = "SnacksDashboardOpened",
            group = vim.api.nvim_create_augroup("dashboard_mouse", {}),
            callback = function()
                vim.keymap.set("n", "<LeftRelease>", click_item, { buffer = true, desc = "Open clicked item" })
                hide_cursor_on(vim.api.nvim_get_current_buf())
            end,
        })
    end,
    config = function(_, opts)
        require("snacks").setup(opts)
        hover_selects_row()
    end,
    opts = {
        styles = {
            dashboard = { -- the selected row is highlighted and bold like the sidebar's (catppuccin.lua)
                wo = {
                    cursorline = true,
                    winhighlight = "Normal:SnacksDashboardNormal,NormalFloat:SnacksDashboardNormal,CursorLine:NeoTreeCursorLine",
                },
            },
        },
        dashboard = {
            enabled = true,
            preset = {
                keys = {
                    { icon = "\u{ea7f} ", key = "n", desc = "New File", action = ":ene | startinsert" },
                    { icon = "\u{ea7b} ", key = "f", desc = "Find File", action = ":Telescope find_files" },
                    { icon = "\u{ea6d} ", key = "g", desc = "Find Text", action = ":Telescope live_grep" },
                    { icon = "\u{eb51} ", key = "c", desc = "Config", action = ":Oil " .. vim.fn.stdpath("config") },
                    { icon = "\u{eb29} ", key = "l", desc = "Plugins", action = ":Lazy" },
                    { icon = "\u{ea85} ", key = "s", desc = "Restore Session", section = "session" }, -- persistence.lua
                    { icon = "\u{ea76} ", key = "q", desc = "Quit", action = ":qa" },
                },
            },
            sections = {
                rainbow_logo,
                { section = "keys", gap = 1, padding = 1 },
                {
                    icon = "\u{ea82} ",
                    title = "RECENT FILES",
                    key = "r", -- r or clicking the title searches all recent files
                    action = ":Telescope oldfiles",
                    section = "recent_files",
                    cwd = true,
                    limit = 5,
                    indent = 2,
                    padding = 1,
                },
                { icon = "\u{ea83} ", title = "PROJECTS", section = "projects", limit = 5, indent = 2, padding = 1 },
                git_status,
                { section = "startup" },
            },
        },
    },
}
