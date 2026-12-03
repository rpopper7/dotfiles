return {
    -- syntax highlighting and indentation that understands the code's structure
    "nvim-treesitter/nvim-treesitter",
    branch = "main", -- the rewrite (master is old, frozen version); needs tree-sitter-cli
    lazy = false, -- main branch doesn't support lazy loading
    build = ":TSUpdate", -- update parsers when the plugin updates
    config = function()
        require("nvim-treesitter").install({
            "bash",
            "css",
            "gitignore",
            "json",
            "html",
            "javascript",
            "lua",
            "toml",
            "tsx",
            "typescript",
            "yaml",
        })
        -- turn it on for each file whose language has a parser (main doesn't do this itself)
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("treesitter_start", {}),
            callback = function(args)
                if pcall(vim.treesitter.start, args.buf) then
                    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    vim.wo[0][0].foldmethod = "expr" -- fold by functions and blocks
                    vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
                end
            end,
        })
    end,
}
