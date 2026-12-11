-- language servers: settings shared by all of them, and turning on each one in lsp/
-- returns the servers' names for plugins/mason.lua, which installs them

-- the messages themselves show in a box by the cursor, see ui/problems.lua
vim.diagnostic.config({
    severity_sort = true, -- errors before warnings
    signs = { -- the line number turns red for errors, yellow for warnings, teal for hints
        numhl = {
            [vim.diagnostic.severity.ERROR] = "DiagnosticError",
            [vim.diagnostic.severity.WARN] = "DiagnosticWarn",
            [vim.diagnostic.severity.HINT] = "DiagnosticHint",
        },
    },
})

-- color codes like "#ff9e65" get a colored square before them, not a colored background
vim.lsp.document_color.enable(true, nil, { style = "virtual" })

-- every file in lsp/ is a server, named after the file
local servers = {}
for file in vim.fs.dir(vim.fn.stdpath("config") .. "/lsp") do
    local name = file:match("^(.+)%.lua$") -- skips other files, like macOS's .DS_Store
    if name then
        table.insert(servers, name)
    end
end
vim.lsp.enable(servers)

return servers
