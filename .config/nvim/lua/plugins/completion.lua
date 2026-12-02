return {
    -- autocomplete popup as you type (language server, paths, snippets, words in file)
    "saghen/blink.cmp",
    version = "1.*", -- release versions come with a prebuilt (fast) matcher
    opts = {
        keymap = { preset = "default" },
        completion = {
            documentation = { auto_show = true, auto_show_delay_ms = 200 }, -- show docs beside menu
        },
    },
}
