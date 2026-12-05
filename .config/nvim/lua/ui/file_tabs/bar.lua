-- how the tab bar looks, drawn by heirline.lua
local controls = require("ui.file_tabs.controls")
local M = {}

-- SETTINGS
local PADDING = "  "
local DOT = "●  "
local CLOSE = "\u{f0156}  "
local BORDER = "│"
local ARROW_WIDTH = 3 -- the arrow with a space on each side
local ARROWS = 2 -- the first two children are the arrows, the tabs come after

-- STATE, filled in as the tabs are drawn, columns from 0
local tab_info = {} -- per file: label, icon and its color, the button's column in the tab, the tab's width
local bars = {} -- per window: where the next tab starts, each tab's button column, which sides have hidden tabs

-- the close button under the mouse, an unsaved dot turns into x there
local hovered_button = require("util.mouse").on_hover("file_tabs", function(pos)
    local bar = controls.mouse_on_tabs(pos) and bars[pos.winid]
    for buf, col in pairs(bar and bar.buttons or {}) do
        if pos.wincol - 1 == col or pos.wincol - 1 == col + 1 then -- the button or the space after it
            return pos.winid, buf
        end
    end
end, function()
    vim.cmd.redrawstatus({ bang = true }) -- every window's bar, cheap enough on hover changes
end)

-- HELPERS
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

-- tells a click which tab it was on
local function tab_buf(self)
    return self.bufnr
end

-- a tab's name is the file's name, with its folder when two open files share a name
local function describe_tabs(bufs)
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
        local button_col = vim.api.nvim_strwidth(PADDING .. icon .. " " .. label .. " ")
        tab_info[buf] = {
            label = label,
            icon = icon,
            icon_color = color,
            button_col = button_col,
            width = button_col + vim.api.nvim_strwidth(CLOSE .. BORDER),
        }
    end
end

-- PARTS OF THE TAB BAR, smallest first
local Border = { provider = BORDER, hl = border_hl }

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

-- x to close, or an orange dot while unsaved that turns into x under the mouse
local Button = {
    init = function(self)
        local win, buf = hovered_button()
        local hovered = win == vim.api.nvim_get_current_win() and buf == self.bufnr
        self.dot = vim.bo[self.bufnr].modified and not hovered
    end,
    provider = function(self)
        return self.dot and DOT or CLOSE
    end,
    hl = function(self)
        return self.dot and { fg = palette().peach } or {}
    end,
    on_click = {
        minwid = tab_buf,
        callback = function(_, buf)
            controls.run_in_clicked_window(controls.close, buf)
        end,
        name = "file_tabs_close",
    },
}

-- clicks: left opens, middle closes, right opens the tab menu (right_click_menu.lua)
local click_actions = {
    l = vim.api.nvim_set_current_buf,
    m = controls.close,
    r = function(buf)
        require("ui.right_click_menu").open_tab_menu(function()
            controls.close(buf)
        end)
    end,
}

-- while a tab bar is drawn, its window counts as the current one
local Tab = {
    init = function(self)
        local win = vim.api.nvim_get_current_win()
        self.shown = self.bufnr == vim.api.nvim_get_current_buf() -- this window's file
        self.selected = self.shown and tonumber(vim.g.actual_curwin) == win -- and you're in this window
        local tab, bar = tab_info[self.bufnr], bars[win]
        self.label, self.icon, self.icon_color = tab.label, tab.icon, tab.icon_color
        bar.buttons[self.bufnr] = bar.next_col + tab.button_col
        bar.next_col = bar.next_col + tab.width
    end,
    -- bright and bold in the window you're in, dimmer in other windows, the rest gray and underlined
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
        hl.italic = vim.b[self.bufnr].preview == true -- preview.lua
        return hl
    end,
    on_click = {
        minwid = tab_buf,
        callback = function(_, buf, _, button)
            if click_actions[button] then
                controls.run_in_clicked_window(click_actions[button], buf)
            end
        end,
        name = "file_tabs_click",
    },
    { provider = PADDING },
    Icon,
    Name,
    Button,
    Border,
}

-- shows on a side where tabs are hidden because the window is too narrow for them all
local function arrow(side, icon)
    return {
        provider = function()
            return bars[vim.api.nvim_get_current_win()].hidden[side] and " " .. icon .. " " or ""
        end,
        hl = function()
            return { fg = palette().overlay2, underline = true, sp = separator_color() }
        end,
    }
end

-- draws the left arrow, the tabs that fit, then the right arrow
local Tabs = {
    init = function(self)
        local win = vim.api.nvim_get_current_win()
        local bufs = controls.open_files()
        describe_tabs(bufs)
        for i, buf in ipairs(bufs) do -- a new tab only where the file in that place changed
            if not (self[ARROWS + i] and self[ARROWS + i].bufnr == buf) then
                self[ARROWS + i] = self:new(Tab, ARROWS + i)
                self[ARROWS + i].bufnr = buf
            end
        end
        for i = #self, ARROWS + #bufs + 1, -1 do
            self[i] = nil
        end

        -- fit as many tabs as there's room for, growing out from this window's file so it stays in view
        local shown = math.max(vim.fn.index(bufs, vim.api.nvim_get_current_buf()) + 1, 1)
        local first, last = shown, #bufs > 0 and shown or 0
        local used_width = bufs[shown] and tab_info[bufs[shown]].width or 0
        local max_width = vim.api.nvim_win_get_width(win) - 2 * ARROW_WIDTH
        local function add_if_fits(i)
            local tab = bufs[i] and tab_info[bufs[i]]
            if tab and used_width + tab.width <= max_width then
                used_width = used_width + tab.width
                return true
            end
        end
        repeat
            local grew = false
            if add_if_fits(last + 1) then
                last, grew = last + 1, true
            end
            if add_if_fits(first - 1) then
                first, grew = first - 1, true
            end
        until not grew

        self.pick_child = { 1 }
        for i = first, last do
            table.insert(self.pick_child, ARROWS + i)
        end
        table.insert(self.pick_child, 2)
        bars[win] = {
            next_col = first > 1 and ARROW_WIDTH or 0,
            buttons = {},
            hidden = { left = first > 1, right = last < #bufs },
        }
    end,
    arrow("left", "\u{f104}"),
    arrow("right", "\u{f105}"),
}

-- what heirline.lua draws
M.component = {
    Tabs,
    { provider = "%=", hl = border_hl }, -- the bottom line carries on to the right edge
}

return M
