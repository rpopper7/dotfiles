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
            -- brighter line numbers, easier to read on transparent background
            return { LineNr = { fg = colors.overlay1 } }
        end,
    },
    config = function(_, opts)
        require("catppuccin").setup(opts)
        vim.cmd.colorscheme("catppuccin")
    end,
}
