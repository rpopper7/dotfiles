return {
    -- soft pastel color scheme
    "catppuccin/nvim",
    name = "catppuccin", -- the repo is just called "nvim"
    lazy = false, -- load at startup
    priority = 1000, -- before other plugins, so they all get its colors
    opts = {
        flavour = "auto", -- light or dark, following Neovim's background settings
        background = { light = "latte", dark = "mocha" }, -- latte is the only light flavor
        term_colors = true, -- also color Neovim's :terminal
        transparent_background = true, -- show iTerm's background
        auto_integrations = true, -- theme installed plugins to match
        custom_highlights = function(colors)
            local darken = require("catppuccin.utils.colors").darken
            return {
                -- brighter line numbers, easier to read on transparent background
                LineNr = { fg = colors.overlay1 },
                NeoTreeGitUntracked = { fg = colors.green }, -- new files green in the sidebar, like VS Code
                NeoTreeCurrentFile = { bg = colors.surface1, style = { "bold" } }, -- the open file's row (neotree.lua)
                -- Git changes in VS Code's colors: blue changed (gitsigns.lua), red old and green new words (codediff.lua)
                GitSignsChange = { fg = colors.blue },
                GitChangedWordsOld = { bg = darken(colors.red, 0.4, colors.base) },
                GitChangedWordsNew = { bg = darken(colors.green, 0.4, colors.base) },
            }
        end,
    },
    config = function(_, opts)
        require("catppuccin").setup(opts)
        vim.cmd.colorscheme("catppuccin")
    end,
}
