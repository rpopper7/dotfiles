-- the file tabs in each file window's top bar, heirline.lua draws them
local closetab = require("ui.closetab")
local wins = require("util.wins")
local M = {}

local TABS = "%{%v:lua.require'heirline'.eval_winbar()%}" -- what heirline puts in a file window's winbar

-- is the mouse over a file window's tabs? the sidebar has a top bar too
function M.mouse_on_tabs(pos)
    return pos.winid ~= 0 and pos.winrow == 1 and vim.wo[pos.winid].winbar == TABS
end

local function palette()
    return require("catppuccin.palettes").get_palette()
end

-- lines around the tabs are the colour of the sidebar's edge
local function separator_color()
    return vim.api.nvim_get_hl(0, { name = "WinSeparator", link = false }).fg
end

-- the line between tabs, with the bottom line under it
-- iTerm2 draws the underline a little above the row's bottom, so the line pokes just below it
local function border_hl()
    return { fg = separator_color(), underline = true, sp = separator_color() }
end

local Border = { provider = "│", hl = border_hl }

-- filled in as the tabs are drawn, columns from 0
local tab_info = {} -- per file: label, icon, icon color, and how wide its tab is
local positions = {} -- per window: next free column, and where each tab's button is, for hovering
local overflow = {} -- per window: are tabs hidden to the left or right

-- the close button under the mouse, an unsaved dot turns into x there
local hovered_button = require("ui.mouse").on_hover("tabbar", function(pos)
    local positions_here = pos.winrow == 1 and positions[pos.winid]
    if positions_here and M.mouse_on_tabs(pos) then
        for buf, col in pairs(positions_here.buttons) do
            if pos.wincol - 1 == col or pos.wincol - 1 == col + 1 then -- the button or the space after it
                return pos.winid, buf
            end
        end
    end
end, function(win)
    vim.api.nvim__redraw({ win = win, winbar = true })
end)

-- clicks: left opens, middle closes, right opens tab menu (menu.lua)
local click_actions = {
    l = vim.api.nvim_set_current_buf,
    m = closetab.close,
    r = function(buf)
        require("ui.menu").open_tab_menu(function()
            closetab.close(buf)
        end)
    end,
}

-- the file's icon in its own color
local Icon = {
    provider = function(self)
        return self.icon .. " "
    end,
    hl = function(self)
        return { fg = self.icon_color }
    end,
}

-- the name turns yellow while the file has unsaved changes
local Name = {
    provider = function(self)
        return self.label .. " "
    end,
    hl = function(self)
        return vim.bo[self.bufnr].modified and { fg = palette().yellow } or {}
    end,
}

-- x to close, or an orange dot if unsaved that turns into x under the mouse
-- clicking either closes, asking first if unsaved
local Button = {
    init = function(self)
        local win, buf = hovered_button()
        local hovered = win == vim.api.nvim_get_current_win() and buf == self.bufnr
        self.dot = vim.bo[self.bufnr].modified and not hovered
    end,
    provider = function(self)
        return self.dot and "●  " or "\u{f0156}  "
    end,
    hl = function(self)
        return self.dot and { fg = palette().peach } or {}
    end,
    on_click = {
        minwid = function(self)
            return self.bufnr
        end,
        callback = function(_, buf)
            closetab.in_clicked_split(closetab.close)(buf)
        end,
        name = "tabbar_close",
    },
}

local Tab = {
    -- while a bar is drawn its split counts as the current one
    -- selected: this split's file and you're in this split; shown: this split's file
    init = function(self)
        local win = vim.api.nvim_get_current_win()
        self.shown = self.bufnr == vim.api.nvim_get_current_buf()
        self.selected = self.shown and tonumber(vim.g.actual_curwin) == win
        local tab = tab_info[self.bufnr]
        self.label, self.icon, self.icon_color = tab.label, tab.icon, tab.icon_color
        -- note where the button lands
        local positions_here = positions[win]
        positions_here.buttons[self.bufnr] = positions_here.next_col + tab.button
        positions_here.next_col = positions_here.next_col + tab.width
    end,
    -- selected: bright and bold; other split's file: dimmer; both clear with no line under, open to the file
    -- the rest gray, with the bottom line; the preview tab (previewtab.lua) in italic
    hl = function(self)
        local C = palette()
        local hl
        if self.selected then
            hl = { fg = C.text, bold = true }
        elseif self.shown then
            hl = { fg = C.overlay2 }
        else
            hl = { fg = C.overlay1, bg = C.surface0, underline = true, sp = separator_color() }
        end
        hl.italic = vim.b[self.bufnr].preview == true
        return hl
    end,
    on_click = {
        minwid = function(self)
            return self.bufnr
        end,
        callback = function(_, buf, _, button)
            if click_actions[button] then
                closetab.in_clicked_split(click_actions[button])(buf)
            end
        end,
        name = "tabbar_click",
    },
    { provider = "  " },
    Icon,
    Name,
    Button,
    Border,
}

-- open files in tab order: listed ones minus the empty page, the preview last
local function files()
    local normal, preview = {}, {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buflisted and not wins.is_empty_page(buf) then
            table.insert(vim.b[buf].preview and preview or normal, buf)
        end
    end
    return vim.list_extend(normal, preview)
end

-- a tab's name is the file's name, with its folder when two open files share a name
local function describe(bufs)
    local names, count = {}, {}
    for _, buf in ipairs(bufs) do
        names[buf] = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
        count[names[buf]] = (count[names[buf]] or 0) + 1
    end
    for _, buf in ipairs(bufs) do
        local name = names[buf]
        local label = name
        if name == "" then
            label = "[No Name]"
        elseif count[name] > 1 then
            label = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":h:t") .. "/" .. name
        end
        local icon, color = require("nvim-web-devicons").get_icon_color(name, nil, { default = true })
        -- padding, icon and space, name and space; then button and its spaces, border
        local button = 2 + vim.api.nvim_strwidth(icon) + 1 + vim.api.nvim_strwidth(label) + 1
        tab_info[buf] = { label = label, icon = icon, icon_color = color, button = button, width = button + 3 + 1 }
    end
end

-- arrows where tabs are hidden because the window is too narrow for them all
local ARROW_WIDTH = 3
local function arrow(side, icon)
    return {
        provider = function()
            return overflow[vim.api.nvim_get_current_win()][side] and " " .. icon .. " " or ""
        end,
        hl = function()
            return { fg = palette().overlay2, underline = true, sp = separator_color() }
        end,
    }
end

-- children: the two arrows, then a tab for each file
-- pick_child draws the left arrow, the tabs that fit, then the right arrow
local Tabs = {
    init = function(self)
        local win, shown_buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
        local bufs = files()
        describe(bufs)
        local shown_index = 1
        for i, buf in ipairs(bufs) do
            if buf == shown_buf then
                shown_index = i
            end
            local child = self[i + 2]
            if not (child and child.bufnr == buf) then
                self[i + 2] = self:new(Tab, i + 2)
                self[i + 2].bufnr = buf
            end
        end
        for i = #self, #bufs + 3, -1 do
            self[i] = nil
        end

        -- fit as many tabs as there's room for, growing out from this split's file so it stays in view
        local max_width = vim.api.nvim_win_get_width(win) - 2 * ARROW_WIDTH
        local first, last, used_width =
            shown_index, shown_index, bufs[shown_index] and tab_info[bufs[shown_index]].width or 0
        local grew = #bufs > 0
        while grew do
            grew = false
            if last < #bufs and used_width + tab_info[bufs[last + 1]].width <= max_width then
                last, used_width, grew = last + 1, used_width + tab_info[bufs[last + 1]].width, true
            end
            if first > 1 and used_width + tab_info[bufs[first - 1]].width <= max_width then
                first, used_width, grew = first - 1, used_width + tab_info[bufs[first - 1]].width, true
            end
        end
        if #bufs == 0 then
            first, last = 1, 0
        end

        self.pick_child = { 1 }
        for i = first, last do
            table.insert(self.pick_child, i + 2)
        end
        table.insert(self.pick_child, 2)
        overflow[win] = { left = first > 1, right = last < #bufs }
        positions[win] = { next_col = first > 1 and ARROW_WIDTH or 0, buttons = {} }
    end,
    arrow("left", "\u{f104}"),
    arrow("right", "\u{f105}"),
}

-- the next or previous tab's file, in tab order, wrapping around; step is 1 or -1
function M.cycle(step)
    local bufs = files()
    if #bufs == 0 or not wins.is_file() then
        return
    end
    local index = vim.fn.index(bufs, vim.api.nvim_get_current_buf()) -- from 0, -1 if not a tab (the empty page)
    vim.api.nvim_set_current_buf(bufs[index < 0 and 1 or (index + step) % #bufs + 1])
end

vim.keymap.set("n", "<S-h>", function()
    M.cycle(-1)
end, { desc = "Previous tab" })
vim.keymap.set("n", "<S-l>", function()
    M.cycle(1)
end, { desc = "Next tab" })
vim.keymap.set("n", "<leader>x", function()
    closetab.close()
end, { desc = "Close tab" })

-- scrolling over the tabs switches files, anywhere else scrolls as usual
local last_switch = 0
local function scroll_tabs(key, step)
    return function()
        local pos = vim.fn.getmousepos()
        if not M.mouse_on_tabs(pos) then
            return key
        end
        if vim.uv.now() - last_switch > 150 then -- one swipe sends many scroll events
            last_switch = vim.uv.now()
            vim.schedule(function()
                vim.api.nvim_set_current_win(pos.winid)
                M.cycle(step)
            end)
        end
        return ""
    end
end

-- wheel, its normal scroll (left/right swapped by macOS natural scrolling), which way to move through the tabs
for _, map in ipairs({
    { wheel = "<ScrollWheelUp>", scroll = "<ScrollWheelUp>", step = -1 },
    { wheel = "<ScrollWheelDown>", scroll = "<ScrollWheelDown>", step = 1 },
    { wheel = "<ScrollWheelLeft>", scroll = "<ScrollWheelRight>", step = 1 },
    { wheel = "<ScrollWheelRight>", scroll = "<ScrollWheelLeft>", step = -1 },
}) do
    vim.keymap.set({ "n", "i", "v" }, map.wheel, scroll_tabs(map.scroll, map.step), { expr = true })
end

local group = vim.api.nvim_create_augroup("tabbar", {})
vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, { -- update the tabs in every file window
    group = group,
    callback = function()
        vim.schedule(function()
            vim.cmd("redrawstatus!")
        end)
    end,
})
-- the empty page has no tab, delete it once a file replaces it
vim.api.nvim_create_autocmd("BufHidden", {
    group = group,
    callback = function(args)
        if wins.is_empty_page(args.buf) then
            vim.schedule(function()
                pcall(vim.api.nvim_buf_delete, args.buf, {})
            end)
        end
    end,
})
-- what heirline.lua draws
M.component = {
    Tabs,
    { provider = "%=", hl = border_hl }, -- the bottom line carries on to the right edge
}

return M
