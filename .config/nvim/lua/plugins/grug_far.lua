return {
    -- find and replace across files, with a preview of every change
    "MagicDuck/grug-far.nvim",
    keys = {
        {
            "<leader>fr",
            function()
                -- the same key opens and closes it, like - for oil and Space e for the sidebar
                require("grug-far").toggle_instance({ instanceName = "replace", transient = true })
            end,
            desc = "Search and replace in all files",
        },
    },
    opts = {
        keymaps = { close = { n = "q" } }, -- q closes it, like help and plugin windows
        windowCreationCommand = "botright vsplit", -- a full-height panel on the right, results open in the file on the left
        engines = {
            ripgrep = {
                placeholders = { -- hints in the empty boxes, in plain words instead of regex examples
                    search = "text to find",
                    replacement = "change it to, leave empty to delete it",
                    filesFilter = "only some files, like *.tsx (one per line)",
                    flags = "search options, like --ignore-case",
                    paths = "only some folders, like ./src",
                },
            },
        },
    },
}
