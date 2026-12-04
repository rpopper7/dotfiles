return {
    -- status bar at the bottom of the screen
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- file type icons
    opts = {
        options = {
            theme = "catppuccin-nvim", -- follows the catppuccin flavor
            globalstatus = true, -- one status bar across the bottom, not one per window
        },
        sections = {
            -- lualine's default right side, plus a count of plugin updates
            lualine_x = {
                { -- clickable buttons
                    function()
                        return "\u{ea6d}"
                    end,
                    on_click = function()
                        vim.cmd("Telescope live_grep")
                    end,
                },
                {
                    function()
                        return "\u{ea94}"
                    end,
                    on_click = function()
                        vim.cmd("Telescope find_files")
                    end,
                },
                {
                    require("lazy.status").updates,
                    cond = require("lazy.status").has_updates,
                    color = { fg = "#ff9e65" }, -- orange
                },
                "encoding",
                "fileformat",
                "filetype",
            },
        },
    },
}
