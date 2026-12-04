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
        transparent_background = true, -- show the terminal's background
        auto_integrations = true, -- theme installed plugins to match
        custom_highlights = function(colors)
            local darken = require("catppuccin.utils.colors").darken
            return {
                -- brighter line numbers, easier to read on transparent background
                LineNr = { fg = colors.overlay1 },
                NeoTreeGitUntracked = { fg = colors.green }, -- new files green in the sidebar
                NeoTreeHover = { link = "PmenuSel" }, -- the row under the mouse (neotree/window.lua)
                NeoTreeCurrentFile = { bg = colors.surface1, style = { "bold" } }, -- the open file's row (neotree.lua)
                NeoTreeHiddenCursor = { blend = 100, nocombine = true }, -- see-through: no text cursor in the sidebar
                -- Git changes: blue changed lines (gitsigns.lua), red old and green new words (codediff.lua)
                GitSignsChange = { fg = colors.blue },
                GitChangedWordsOld = { bg = darken(colors.red, 0.4, colors.base) },
                GitChangedWordsNew = { bg = darken(colors.green, 0.4, colors.base) },
                -- search - the match you're on is solid blue, like the soft blue of the others
                Search = { fg = colors.yellow, style = { "bold", "underline" } },
                CurSearch = { bg = colors.yellow, fg = colors.mantle, style = { "bold", "underline" } },
                IncSearch = { link = "CurSearch" },
            }
        end,
    },
    config = function(_, opts)
        require("catppuccin").setup(opts)
        vim.cmd.colorscheme("catppuccin")
    end,
}
