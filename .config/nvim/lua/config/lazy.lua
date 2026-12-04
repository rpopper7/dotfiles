-- install lazy.nvim on first run (lazy.nvim's official snippet)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
    local lazyrepo = "https://github.com/folke/lazy.nvim.git"
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
    spec = { { import = "plugins" } }, -- load every file in lua/plugins
    checker = { enabled = true }, -- check for plugin updates in background
    rocks = { enabled = false }, -- no plugins need luarocks
    change_detection = { notify = false }, -- reload plugin files on save without a popup
    performance = {
        rtp = { disabled_plugins = { "netrwPlugin" } }, -- using neotree instead, removes flash of this first
    },
})
