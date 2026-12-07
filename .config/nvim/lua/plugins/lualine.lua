-- a clickable icon that runs a command
local function button(icon, command)
    return {
        function()
            return icon
        end,
        on_click = function()
            vim.cmd(command)
        end,
    }
end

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
            -- search & find-files buttons, then lualine's default right side + plugin update count
            lualine_x = {
                button("\u{ea6d}", "Telescope live_grep"),
                button("\u{ea94}", "Telescope find_files"),
                {
                    require("lazy.status").updates,
                    cond = require("lazy.status").has_updates,
                    color = function()
                        return { fg = require("catppuccin.palettes").get_palette().peach }
                    end,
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
