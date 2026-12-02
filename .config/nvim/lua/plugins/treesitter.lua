return {
    -- incrementally parses for better syntax highlighting and code navigation
    -- main branch: master is frozen and breaks on nvim 0.12; needs tree-sitter-cli
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
        require("nvim-treesitter").install({
            "bash",
            "css",
            "gitignore",
            "html",
            "javascript",
            "lua",
            "tsx",
            "typescript",
        })
        vim.api.nvim_create_autocmd("FileType", {
            callback = function(args)
                if pcall(vim.treesitter.start, args.buf) then
                    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })
    end,
}
