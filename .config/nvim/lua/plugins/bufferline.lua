return {
    -- clickable file tabs across the top
    "akinsho/bufferline.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons", "nvim-mini/mini.bufremove" }, -- file icons; closing a file keeps the window
    event = "VeryLazy",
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
                always_show_bufferline = false, -- hide the row while only 1 file is open
                offsets = { { filetype = "neo-tree", separator = true } }, -- start the tabs after the sidebar
            },
        }
    end,
}
