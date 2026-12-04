-- the current file's tab is clear like the editor and the others are gray
local function highlights()
    local C = require("catppuccin.palettes").get_palette()
    local theme = require("catppuccin.special.bufferline").get_theme({
        styles = { "bold" }, -- catppuccin's default adds italic: here italic only means preview (the group below)
        custom = {
            all = {
                -- other tabs dim, but readable on gray; tabs current in another window (visible) full color
                background = { fg = C.overlay1 },
                buffer = { fg = C.overlay1 }, -- the preview tab's colors start from this one
                duplicate = { fg = C.overlay1 },
                close_button = { fg = C.overlay1 },
                buffer_visible = { fg = C.text },
                duplicate_visible = { fg = C.text },
                close_button_visible = { fg = C.text },
            },
        },
    })()
    for name, hl in pairs(theme) do -- catppuccin leaves every tab clear on a transparent background
        if
            name ~= "fill"
            and name ~= "offset_separator"
            and not name:match("_selected$")
            and not name:match("_visible$")
        then
            hl.bg = C.surface0
        end
    end
    return theme
end

-- keeps the window open, and asks first if unsaved
local function close(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    local remove = require("mini.bufremove")
    local win = vim.api.nvim_get_current_win()
    local shown_elsewhere = #vim.fn.win_findbuf(buf) > (vim.api.nvim_win_get_buf(win) == buf and 1 or 0)
    if vim.api.nvim_win_get_buf(win) == buf and shown_elsewhere then
        remove.unshow_in_window(win) -- still open in another split: only leave this one
        return
    elseif not vim.bo[buf].modified then
        remove.delete(buf)
        return
    end

    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
    local buttons = {
        { label = "Don't Save", key = "d", run = function() remove.delete(buf, true) end },
        { label = "Cancel", key = "c" },
    }
    if name ~= "" then -- a file with no name has nowhere to save to
        table.insert(buttons, 1, {
            label = "Save",
            key = "s",
            default = true,
            run = function()
                local ok, err = pcall(vim.api.nvim_buf_call, buf, vim.cmd.write)
                if ok then
                    remove.delete(buf)
                else
                    vim.notify(err, vim.log.levels.ERROR)
                end
            end,
        })
    end
    require("ui.confirm").ask({ { name ~= "" and name or "This file", "Title" }, { " has unsaved changes" } }, buttons)
end

-- tab clicks run in the split that was current so switch to the one clicked first
-- bufferline's commands call close too, so only switch for a real click
local function in_clicked_split(action)
    return function(buf)
        local win = vim.fn.getmousepos().winid
        if win ~= 0 and require("ui.mouse").clicking() then
            vim.api.nvim_set_current_win(win)
        end
        action(buf)
    end
end

return {
    -- clickable file tabs, shown above each file window by filetabs.lua
    "akinsho/bufferline.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons", "nvim-mini/mini.bufremove" },
    event = "VeryLazy",
    keys = {
        { "<S-h>", "<Cmd>BufferLineCyclePrev<CR>", desc = "Previous tab" },
        { "<S-l>", "<Cmd>BufferLineCycleNext<CR>", desc = "Next tab" },
        { "<leader>x", close, desc = "Close tab" },
    },
    opts = function() -- a function so catppuccin is loaded first
        local groups = require("bufferline.groups")
        local preview = { -- the preview tab (previewtab.lua) goes last, in italic
            name = "preview",
            highlight = { italic = true },
            separator = { style = groups.separator.none },
            matcher = function(buf)
                return vim.b[buf.id].preview == true
            end,
        }
        return {
            highlights = highlights,
            options = {
                groups = { items = { groups.builtin.ungrouped, preview } },
                indicator = { style = "none" }, -- no colored line; the gray tabs show which is current
                close_command = in_clicked_split(close), -- x on the tab
                left_mouse_command = in_clicked_split(vim.api.nvim_set_current_buf),
                middle_mouse_command = in_clicked_split(close),
                right_mouse_command = in_clicked_split(function(buf) -- tab menu, in menu.lua
                    require("ui.menu").open_tab_menu(function()
                        close(buf)
                    end)
                end),
                custom_filter = function(buf)
                    return not require("ui.filetabs").is_empty_page(buf)
                end,
                auto_toggle_bufferline = false, -- leave showtabline to config below
                offsets = { { filetype = "neo-tree" } }, -- so it knows the sidebar's width when fitting tabs
            },
        }
    end,
    config = function(_, opts)
        require("bufferline").setup(opts)
        require("ui.filetabs").style_per_split()
        vim.o.showtabline = 0 -- no row across the screen: filetabs.lua shows the tabs in each file window
    end,
}
