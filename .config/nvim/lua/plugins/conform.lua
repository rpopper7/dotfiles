return {
    -- formats code only when asked, from the right-click menu (Lua with stylua)
    "stevearc/conform.nvim",
    lazy = true, -- loads the first time it's used
    init = function()
        -- :FormatFile and :FormatSelection (whole selected lines; conform's own
        -- selection range misses the last character, so stylua skips the last line)
        vim.api.nvim_create_user_command("FormatFile", function()
            require("conform").format()
        end, {})
        vim.api.nvim_create_user_command("FormatSelection", function(args)
            local last_col = #vim.fn.getline(args.line2)
            require("conform").format({ range = { start = { args.line1, 0 }, ["end"] = { args.line2, last_col } } })
        end, { range = true })

        -- right-click menu, like VS Code
        vim.cmd([[
            nnoremenu PopUp.Format\ File <Cmd>FormatFile<CR>
            vnoremenu PopUp.Format\ File <Esc><Cmd>FormatFile<CR>
            vnoremenu PopUp.Format\ Selection :FormatSelection<CR>
        ]])
    end,
    opts = {
        formatters_by_ft = { lua = { "stylua" } },
    },
}
