return {
    -- vertical lines at each indent level, brighter for the block the cursor is in
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl", -- the plugin's Lua module isn't named after the repo
    event = { "BufReadPost", "BufNewFile" },
    opts = {
        indent = { char = "│" }, -- thin line, like VS Code
        scope = { show_start = false, show_end = false }, -- no underline above and below the block
    },
}
