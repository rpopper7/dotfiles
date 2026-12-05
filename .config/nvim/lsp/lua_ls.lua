-- Lua: errors, completion and hover docs, including Neovim's vim.*
return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
    settings = {
        Lua = {
            runtime = { version = "LuaJIT" }, -- the Lua that Neovim runs
            workspace = { library = { vim.env.VIMRUNTIME } }, -- completion and docs for vim.*
        },
    },
}
