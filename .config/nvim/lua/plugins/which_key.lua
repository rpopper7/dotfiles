return {
    -- popup listing the keys that can come next, e.g. after pressing Space
    "folke/which-key.nvim",
    event = "VeryLazy", -- load right after startup
    opts = {
        preset = "helix", -- box with rounded corners
        win = {
            col = 0.5, -- centered
            row = 0.5,
            no_overlap = false, -- stay centered over the cursor, instead of moving below it and stretching to the bottom
            width = { min = 60, max = 0.7 }, -- wide enough for 2 or 3 columns instead of one long list
            padding = { 1, 3 }, -- more room around the edges
            title = " Shortcuts · Leader key is Space ",
            footer = true, -- the group you are in, like Search
        },
        layout = { spacing = 6 }, -- space between the columns
        icons = {
            separator = "→", -- a thinner arrow between key and label
            group = "\u{f024b} ", -- a folder icon on items that open more keys, actions have no icon
            mappings = false, -- no colored icon on every item
            keys = { Space = "" }, -- the title already says the leader is Space, so the bottom shows only the group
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
