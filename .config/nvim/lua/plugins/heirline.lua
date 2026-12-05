return {
    -- draws the file tabs in each file window's top bar
    "rebelot/heirline.nvim",
    dependencies = {
        "nvim-tree/nvim-web-devicons", -- file icons
        "nvim-mini/mini.bufremove", -- closing a tab keeps its window, file_tabs/controls.lua
    },
    lazy = false, -- needs to be set up before first windows open
    config = function()
        require("heirline").setup({
            winbar = require("ui.file_tabs").component,
            opts = {
                -- only file windows get tabs, sidebar keeps its own bar
                disable_winbar_cb = function(args)
                    return vim.bo[args.buf].buftype ~= ""
                end,
            },
        })
        vim.o.showtabline = 0 -- no row across the screen, the tabs are in each file window
    end,
}
