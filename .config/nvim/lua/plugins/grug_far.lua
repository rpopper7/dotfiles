return {
    -- find and replace across files, with a preview of every change
    "MagicDuck/grug-far.nvim",
    keys = {
        {
            "<leader>fr",
            function()
                require("grug-far").open({ transient = true })
            end,
            desc = "Search and replace in all files",
        },
    },
    opts = {
        windowCreationCommand = "botright split", -- a full-width panel along the bottom
        openTargetWindow = { preferredLocation = "above" }, -- open results in the file above it
    },
}
