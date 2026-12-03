-- every language server is a file in lsp/, and its filename is the server's name
-- config/lsp.lua turns them all on, plugins/mason.lua installs them
local servers = {}
for file in vim.fs.dir(vim.fn.stdpath("config") .. "/lsp") do
    local name = file:match("^(.+)%.lua$") -- skips other files, like macOS's .DS_Store
    if name then
        table.insert(servers, name)
    end
end
return servers
