return {
    -- saves your open files and splits per folder when you quit, Restore Session on the dashboard brings them back
    "folke/persistence.nvim",
    event = "BufReadPre", -- starts saving once a file is opened
    init = function()
        -- the sidebar doesn't restore well, so close it before saving
        vim.api.nvim_create_autocmd("User", {
            pattern = "PersistenceSavePre",
            group = vim.api.nvim_create_augroup("persistence_sidebar", {}),
            command = "silent! Neotree close",
        })
    end,
    opts = {},
}
