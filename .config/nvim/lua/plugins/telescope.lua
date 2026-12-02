return {
    -- search popup: files, text in files, open files, help
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope", -- also load when :Telescope is typed
    keys = {
        { "<leader>ff", "<Cmd>Telescope find_files<CR>", desc = "Find files" },
        { "<leader>fg", "<Cmd>Telescope live_grep<CR>", desc = "Search text in files" },
        { "<leader>fb", "<Cmd>Telescope buffers<CR>", desc = "Switch between open files" },
        { "<leader>fh", "<Cmd>Telescope help_tags<CR>", desc = "Search Neovim help" },
        { "<leader>gs", "<Cmd>Telescope git_status<CR>", desc = "Changed files" },
    },
}
