-- like VS Code: the current file's tab is clear like the editor and the others are gray
local function highlights()
    local theme = require("catppuccin.special.bufferline").get_theme()() -- catppuccin colors
    local C = require("catppuccin.palettes").get_palette()
    for name, hl in pairs(theme) do
        if name ~= "fill" and name ~= "offset_separator" then
            local current = name:match("_selected$") or name:match("_visible$") -- visible: cursor is elsewhere
            hl.bg = current and "NONE" or C.surface0
        end
    end
    for _, name in ipairs({ "background", "duplicate", "close_button" }) do
        theme[name].fg = C.overlay1 -- dim, but readable on gray
    end
    for _, name in ipairs({ "buffer_visible", "duplicate_visible", "close_button_visible" }) do
        theme[name].fg = C.text
    end
    for _, hl in pairs(theme) do -- italic only means preview (previewtab.lua)
        hl.style, hl.italic = nil, false
    end
    theme.buffer_selected.bold = true
    return theme
end

-- scrolling over the tabs goes to the previous or next file; anywhere else scrolls as usual
local last_switch = 0
local function scroll_tabs(key, command)
    return function()
        local pos = vim.fn.getmousepos()
        if pos.winid == 0 or pos.winrow ~= 1 or vim.wo[pos.winid].winbar == "" then
            return key
        end
        if vim.uv.now() - last_switch > 150 then -- one swipe sends many scroll events
            last_switch = vim.uv.now()
            vim.schedule(function()
                vim.api.nvim_set_current_win(pos.winid)
                vim.cmd(command)
            end)
        end
        return ""
    end
end

return {
    -- clickable file tabs above the editor (not the sidebar), like VS Code
    "akinsho/bufferline.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons", "nvim-mini/mini.bufremove" }, -- file icons; closing a file keeps the window
    event = "VeryLazy",
    init = function()
        -- close the empty [No Name] buffer (e.g. from `nvim some-folder`) once another file replaces it
        vim.api.nvim_create_autocmd("BufHidden", {
            callback = function(args)
                local buf = args.buf -- unnamed and never edited, so nothing is lost
                if vim.api.nvim_buf_get_name(buf) == "" and vim.bo[buf].buftype == "" and not vim.bo[buf].modified then
                    vim.schedule(function()
                        pcall(vim.api.nvim_buf_delete, buf, {})
                    end)
                end
            end,
        })
        -- show the tabs in each file window's top bar instead of a row across the whole screen,
        -- so the sidebar starts at the top; drop the blank space bufferline leaves for the sidebar
        function _G.FileTabs()
            if not _G.nvim_bufferline then
                return "" -- bufferline not loaded yet
            end
            local tabs, blank = nvim_bufferline(), require("bufferline.offset").get().left
            return tabs:sub(1, #blank) == blank and tabs:sub(#blank + 1) or tabs
        end
        vim.api.nvim_create_autocmd("BufWinEnter", {
            callback = function()
                vim.wo.winbar = vim.bo.buftype == "" and "%{%v:lua.FileTabs()%}" or ""
            end,
        })
        vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, { -- tabs added or closed: update every file window
            callback = function()
                vim.schedule(function()
                    vim.cmd("redrawstatus!")
                end)
            end,
        })
    end,
    keys = {
        { "<S-h>", "<Cmd>BufferLineCyclePrev<CR>", desc = "Previous tab" },
        { "<S-l>", "<Cmd>BufferLineCycleNext<CR>", desc = "Next tab" },
        {
            "<leader>x",
            function()
                require("mini.bufremove").delete()
            end,
            desc = "Close tab",
        },
    },
    opts = function() -- a function so catppuccin is loaded before it's required
        local groups = require("bufferline.groups")
        local preview = { -- the preview tab (previewtab.lua) goes last, in italic
            name = "preview",
            highlight = { italic = true },
            separator = { style = groups.separator.none },
            matcher = function(buf)
                return vim.b[buf.id].preview == true
            end,
        }
        local close = function(buf) -- asks first if unsaved
            require("mini.bufremove").delete(buf)
        end
        return {
            highlights = highlights,
            options = {
                groups = { items = { groups.builtin.ungrouped, preview } },
                indicator = { style = "none" }, -- no orange line; the gray tabs show which is current
                close_command = close, -- the x on each tab
                middle_mouse_command = close, -- middle-click closes as well
                right_mouse_command = false, -- default closes without saving; keep right click for menu
                custom_filter = function(buf) -- no tab for the empty [No Name] page; it gets one once you type in it
                    return vim.api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].modified
                end,
                auto_toggle_bufferline = false, -- leave showtabline alone (see config)
                offsets = { { filetype = "neo-tree" } }, -- so it knows the sidebar's width when fitting tabs
            },
        }
    end,
    config = function(_, opts)
        require("bufferline").setup(opts)
        vim.o.showtabline = 0 -- no row across the whole screen; FileTabs puts the tabs in each file window
        for _, map in ipairs({ -- wheel, what it does off the tabs, what it does on them
            { "<ScrollWheelUp>", "<ScrollWheelUp>", "BufferLineCyclePrev" },
            { "<ScrollWheelDown>", "<ScrollWheelDown>", "BufferLineCycleNext" },
            { "<ScrollWheelLeft>", "<ScrollWheelRight>", "BufferLineCycleNext" }, -- swapped as in keybinds.lua
            { "<ScrollWheelRight>", "<ScrollWheelLeft>", "BufferLineCyclePrev" },
        }) do
            vim.keymap.set({ "n", "i", "v" }, map[1], scroll_tabs(map[2], map[3]), { expr = true })
        end
    end,
}
