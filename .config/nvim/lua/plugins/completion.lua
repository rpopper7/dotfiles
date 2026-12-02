return {
    -- autocomplete popup as you type (language server, paths, snippets, words in file)
    "saghen/blink.cmp",
    version = "1.*", -- release versions come with a prebuilt (fast) matcher
    opts = {
        keymap = { preset = "default" },
        completion = {
            menu = { min_width = 40 }, -- wide enough to not resize as you type
            documentation = { auto_show = true, auto_show_delay_ms = 500 }, -- show docs beside menu once you pause
        },
    },
}
