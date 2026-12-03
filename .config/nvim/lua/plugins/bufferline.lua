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
        local close = function(buf) -- asks first if unsaved
            require("mini.bufremove").delete(buf)
        end
        return {
            highlights = require("catppuccin.special.bufferline").get_theme(), -- catppuccin colors
            options = {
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
    end,
}
