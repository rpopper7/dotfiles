-- Language servers, set up without nvim-lspconfig (Mason installs them, see plugins/mason.lua)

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

-- Lua
vim.lsp.config("lua_ls", {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
    settings = {
        Lua = {
            runtime = { version = "LuaJIT" }, -- the Lua that Neovim runs
            workspace = { library = { vim.env.VIMRUNTIME } }, -- completion and docs for vim.*
        },
    },
})

-- TypeScript/JavaScript
vim.lsp.config("ts_ls", {
    cmd = { "typescript-language-server", "--stdio" },
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
    root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
})

vim.lsp.enable({ "lua_ls", "ts_ls" })
