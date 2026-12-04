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
            -- search & find-files buttons, then lualine's default right side + plugin update count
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
