local dashboard = require("plugins.snacks.dashboard")

return {
    -- the start screen for `nvim` with no file, only the dashboard part of snacks is turned on
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = {
        {
            "<leader>h",
            function()
                if vim.bo.filetype == "snacks_dashboard" then
                    return -- already there, and opening a second one on top errors
                end
                require("snacks").dashboard.open({ win = vim.api.nvim_get_current_win() }) -- in this window, not a popup
            end,
            desc = "Home screen",
        },
    },
    init = dashboard.setup,
    opts = {
        dashboard = {
            enabled = true,
            width = dashboard.WIDTH,
            autokeys = "abeimtuvwxyz", -- keys for GIT STATUS rows, skipping the cells' keys and hjkl
            sections = dashboard.sections,
        },
    },
}
