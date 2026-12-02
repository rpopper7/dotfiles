return {
    -- popup listing the keys that can come next, e.g. after pressing Space
    "folke/which-key.nvim",
    event = "VeryLazy", -- load right after startup
    opts = {
        spec = { -- names for groups of shortcuts
            { "<leader>f", group = "Find" },
            { "<leader>g", group = "Git" },
        },
    },
}
