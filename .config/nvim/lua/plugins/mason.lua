return {
    -- installs, updates and removes language servers and tools to match the list below
    "mason-org/mason.nvim",
    dependencies = {
        "mason-org/mason-lspconfig.nvim", -- lets the list use lsp.lua's server names
        "WhoIsSethDaniel/mason-tool-installer.nvim", -- installs from the list
    },
    build = ":MasonUpdate", -- refresh Mason's package list when it updates
    config = function()
        require("mason").setup()
        require("mason-lspconfig").setup({
            automatic_enable = false, -- servers are enabled in config/lsp.lua
        })
        local installer = require("mason-tool-installer")
        installer.setup({
            ensure_installed = {
                "lua_ls", -- Lua language server
                "ts_ls", -- TypeScript/JavaScript language server
                "tailwindcss", -- Tailwind language server
                "stylua", -- Lua formatter, used by conform.lua
            },
            auto_update = true,
            debounce_hours = 24, -- check for updates at most once a day
        })
        installer.clean() -- uninstall anything not in the list
    end,
}
