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
                NeoTreeCursorLine = { link = "PmenuSel" }, -- the selected row in the sidebar, oil and the dashboard
                TelescopeSelection = { link = "NeoTreeCursorLine" }, -- and in search popups
                NeoTreeCurrentFile = { bg = colors.surface1, style = { "bold" } }, -- the open file's row (same file)
                HiddenCursor = { blend = 100, nocombine = true }, -- see-through: no text cursor in the sidebar and dashboard
                -- Git changes: blue changed lines (gitsigns.lua), red old and green new words (codediff.lua)
                GitSignsChange = { fg = colors.blue },
                GitChangedWordsOld = { bg = darken(colors.red, 0.4, colors.base) },
                GitChangedWordsNew = { bg = darken(colors.green, 0.4, colors.base) },
                -- search - the match you're on is solid yellow, the others yellow text
                Search = { fg = colors.yellow, style = { "bold", "underline" } },
                CurSearch = { bg = colors.yellow, fg = colors.mantle, style = { "bold", "underline" } },
                IncSearch = { link = "CurSearch" },
                ["@markup.strong"] = { fg = colors.text, style = { "bold" } }, -- Markdown bold: white, not pink
                -- find and replace panel (grug_far.lua): labels, file names, matches and changes each get a color
                GrugFarInputLabel = { fg = colors.blue, style = { "bold" } },
                GrugFarResultsPath = { fg = colors.mauve, style = { "bold" } },
                GrugFarResultsMatch = { link = "CurSearch" },
                GrugFarResultsMatchAdded = { link = "GitChangedWordsNew" },
                GrugFarResultsMatchRemoved = { link = "GitChangedWordsOld" },
                GrugFarResultsStats = { fg = colors.peach },
                GrugFarHelpHeaderKey = { fg = colors.peach, style = { "bold" } },
                -- the dashboard (snacks)
                DashboardDivider = { fg = colors.surface1 }, -- lines between sections
                DashboardStartupIcon = { fg = colors.yellow }, -- the "plugins loaded in" line
                DashboardStartupCount = { fg = colors.yellow, style = { "bold" } },
                DashboardStartupText = { fg = colors.yellow, style = { "italic" } },
                DashboardStartupTime = { fg = colors.mauve, style = { "bold" } },
                DashboardButtonBorder = { fg = colors.surface2 }, -- the ACTIONS buttons
                DashboardButtonSelected = { fg = colors.mauve, style = { "bold" } },
                DashboardButtonText = { style = { "bold" } }, -- the selected button's label, keeping its colors
                DashboardUpdates = { fg = colors.peach }, -- "· 3 updates" beside Plugins
                DashboardListSelected = { link = "NeoTreeCursorLine" }, -- a selected recent file or project
                DashboardGitTotal = { fg = colors.text, style = { "bold" } }, -- the git totals line
                DashboardGitAdded = { fg = colors.green, style = { "bold" } },
                DashboardGitRemoved = { fg = colors.red, style = { "bold" } },
                -- the NEOVIM logo, top row to bottom
                DashboardRainbow1 = { fg = colors.red },
                DashboardRainbow2 = { fg = colors.peach },
                DashboardRainbow3 = { fg = colors.yellow },
                DashboardRainbow4 = { fg = colors.green },
                DashboardRainbow5 = { fg = colors.teal },
                DashboardRainbow6 = { fg = colors.blue },
                DashboardRainbow7 = { fg = colors.mauve },
            }
        end,
    },
    config = function(_, opts)
        require("catppuccin").setup(opts)
        vim.cmd.colorscheme("catppuccin")
    end,
}
