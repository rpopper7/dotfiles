return {
    -- popup listing the keys that can come next, e.g. after pressing Space
    "folke/which-key.nvim",
    event = "VeryLazy", -- load right after startup
    opts = {
        preset = "helix", -- small box with rounded corners
        win = {
            col = 0.5, -- centered
            row = 0.5,
            title = " Shortcuts ",
            footer = true, -- the keys pressed so far, like Space > Search
        },
        icons = {
            mappings = false, -- no colored icon on every item
            keys = { Space = "Space" }, -- the word instead of icon
        },
        -- while selecting text, the key list waits for a key like space or g
        defer = function(ctx)
            return ctx.mode == "v" or ctx.mode == "V" or ctx.mode == "<C-V>"
        end,
        spec = { -- names for groups of shortcuts
            { "<leader>b", group = "Buffers" },
            { "<leader>f", group = "Search" },
            { "<leader>g", group = "Git" },
        },
    },
}
