return {
    -- formats code only when asked, from the right-click menu
    "stevearc/conform.nvim",
    lazy = true, -- loads the first time it's used
    init = function()
        -- :FormatFile and :FormatSelection, which formats whole selected lines
        -- conform's own selection range misses the last character, so stylua would skip the last line
        vim.api.nvim_create_user_command("FormatFile", function()
            require("conform").format()
        end, {})
        vim.api.nvim_create_user_command("FormatSelection", function(args)
            local last_col = #vim.fn.getline(args.line2)
            require("conform").format({ range = { start = { args.line1, 0 }, ["end"] = { args.line2, last_col } } })
        end, { range = true })
    end,
    opts = {
        formatters_by_ft = {
            lua = { "stylua" },
            javascript = { "prettier" },
            javascriptreact = { "prettier" },
            typescript = { "prettier" },
            typescriptreact = { "prettier" },
            css = { "prettier" },
            json = { "prettier" },
            jsonc = { "prettier" },
        },
    },
}
