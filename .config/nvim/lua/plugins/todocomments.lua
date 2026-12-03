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
    event = "VeryLazy", -- load right after startup
    keys = {
        { "<leader>ft", "<Cmd>TodoTelescope<CR>", desc = "Find TODOs" },
    },
    opts = {},
    config = function(_, opts)
        require("todo-comments").setup(opts)
        -- redraw when a file loads: the first file after a bare `nvim` reuses the empty buffer and stays uncolored
        vim.api.nvim_create_autocmd("BufReadPost", {
            group = vim.api.nvim_create_augroup("todocomments", {}),
            callback = function()
                vim.schedule(require("todo-comments.highlight").update)
            end,
        })
    end,
}
