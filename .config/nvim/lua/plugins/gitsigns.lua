return {
    -- Git change bars in the margin (drawn by statuscolumn.lua), blame and change peek
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPost", "BufNewFile" }, -- load when a file opens
    keys = {
        { "<leader>gb", "<Cmd>Gitsigns blame_line<CR>", desc = "Who changed this line, and when" },
        { "<leader>gp", "<Cmd>Gitsigns preview_hunk<CR>", desc = "Peek at this change" },
        { "]c", "<Cmd>Gitsigns nav_hunk next<CR>", desc = "Next change" },
        { "[c", "<Cmd>Gitsigns nav_hunk prev<CR>", desc = "Previous change" },
    },
    opts = {
        signs = { -- VS Code-style thin bars
            add = { text = "▎" },
            change = { text = "▎" },
            changedelete = { text = "▎" },
            untracked = { text = "▎" },
            delete = { text = "▸" },
            topdelete = { text = "▸" },
        },
        signs_staged_enable = false, -- only changes not yet staged, like VS Code's margin
    },
}
