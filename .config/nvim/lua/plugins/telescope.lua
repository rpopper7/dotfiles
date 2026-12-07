return {
    -- search popup: files, text in files, open files, help
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope", -- also load when :Telescope is typed
    keys = {
        { "<leader>ff", "<Cmd>Telescope find_files<CR>", desc = "Search files by name" },
        { "<leader>fg", "<Cmd>Telescope live_grep<CR>", desc = "Search text in all files" },
        { "<leader>fb", "<Cmd>Telescope buffers<CR>", desc = "Search open files" },
        { "<leader>fo", "<Cmd>Telescope oldfiles<CR>", desc = "Search recent files" },
        {
            "<leader>fp",
            function()
                require("util.projects").pick()
            end,
            desc = "Search projects", -- recent ones and everything in ~/Dev (util/projects.lua)
        },
        { "<leader>fh", "<Cmd>Telescope help_tags<CR>", desc = "Search Neovim help" },
    },
}
