return {
    -- highlights keywords in comments; these show each style:
    -- FIX:
    -- TODO:
    -- HACK:
    -- WARN:
    -- NOTE:
    -- PERF:
    -- TEST:
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = { "BufReadPost", "BufNewFile" }, -- load when a file opens
    keys = {
        { "<leader>ft", "<Cmd>TodoTelescope<CR>", desc = "Find TODOs" },
    },
    opts = {},
}
