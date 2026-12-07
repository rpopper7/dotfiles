return {
    -- status bar at the bottom of the screen
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- file type icons
    opts = {
        options = {
            theme = "catppuccin-nvim", -- follows the catppuccin flavor
            globalstatus = false, -- each window has its own status bar, showing its file
        },
        extensions = { "neo-tree", "oil" }, -- the sidebar and folder lists show their folder in the status bar
        sections = {
            lualine_c = { { "filename", path = 1 } }, -- the path inside the project, like app/login/page.tsx
            -- plugin update count, file type
            lualine_x = {
                {
                    require("lazy.status").updates,
                    cond = require("lazy.status").has_updates,
                    color = function()
                        return { fg = require("catppuccin.palettes").get_palette().peach }
                    end,
                },
                "filetype",
            },
        },
        inactive_sections = { -- the other splits
            lualine_c = { { "filename", path = 1 } },
            lualine_x = { "location" },
        },
    },
    config = function(_, opts)
        require("lualine").setup(opts)
        -- : / and right-click show the right mode right away, not after lualine's timer
        vim.api.nvim_create_autocmd({ "CmdlineEnter", "MenuPopup" }, {
            group = vim.api.nvim_create_augroup("lualine_refresh", {}),
            callback = function()
                require("lualine").refresh({ place = { "statusline" }, force = true })
                vim.cmd.redrawstatus()
            end,
        })
    end,
}
