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
        extensions = { "neo-tree" }, -- just the folder name under the sidebar
    },
}
