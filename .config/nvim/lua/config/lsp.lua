-- Language servers: settings shared by all of them, and which ones are on
-- Each server is a file with settings in lsp/<name>.lua
-- Mason installs them (plugins/mason.lua)

vim.diagnostic.config({
    virtual_text = { current_line = true }, -- message on the cursor's line only
    severity_sort = true, -- errors before warnings
    signs = { -- no icons; the line number turns red for errors, yellow for warnings
        text = { "", "", "", "" }, -- one per severity: error, warning, info, hint
        numhl = { "DiagnosticError", "DiagnosticWarn" },
    },
})

-- color codes like "#ff9e65" get a colored square before them, not a colored background
vim.lsp.document_color.enable(true, nil, { style = "virtual" })

vim.lsp.enable({
    "lua_ls", -- Lua
    "ts_ls", -- TypeScript/Javascript
    "tailwindcss", -- Tailwind classes
})
