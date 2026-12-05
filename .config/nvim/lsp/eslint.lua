-- ESLint: the project's lint rules as you type, plus :LspEslintFixAll
return {
    cmd = { "vscode-eslint-language-server", "--stdio" },
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
    -- only start in projects with an ESLint config, using its folder as the root
    root_markers = { "eslint.config.mjs", "eslint.config.js", "eslint.config.ts", ".eslintrc.json" },
    workspace_required = true,

    -- :LspEslintFixAll fixes everything ESLint can fix in the file
    on_attach = function(client, bufnr)
        vim.api.nvim_buf_create_user_command(bufnr, "LspEslintFixAll", function()
            client:request_sync("workspace/executeCommand", {
                command = "eslint.applyAllFixes",
                -- buf_versions isn't in Neovim's docs, but it's what nvim-lspconfig uses
                arguments = { { uri = vim.uri_from_bufnr(bufnr), version = vim.lsp.util.buf_versions[bufnr] } },
            }, nil, bufnr)
        end, {})
    end,

    -- the server expects every one of these to be set, even to its default
    settings = {
        validate = "on",
        useESLintClass = false,
        experimental = {},
        codeActionOnSave = { enable = false, mode = "all" },
        format = false, -- prettier formats, eslint only checks
        quiet = false,
        onIgnoredFiles = "off",
        rulesCustomizations = {},
        run = "onType",
        problems = { shortenToSingleLine = false },
        nodePath = "",
        workingDirectory = { mode = "auto" },
        codeAction = {
            disableRuleComment = { enable = true, location = "separateLine" },
            showDocumentation = { enable = true },
        },
    },

    -- tell the server where a project is
    before_init = function(_, config)
        if config.root_dir then
            config.settings.workspaceFolder = {
                uri = vim.uri_from_fname(config.root_dir),
                name = vim.fn.fnamemodify(config.root_dir, ":t"),
            }
        end
    end,

    -- messages the server sends to the editor
    handlers = {
        ["eslint/openDoc"] = function(_, result) -- "show documentation for this rule"
            if result then
                vim.ui.open(result.url)
            end
            return {}
        end,
        ["eslint/confirmESLintExecution"] = function() -- "may I run this project's ESLint?"
            return 4 -- yes
        end,
        ["eslint/probeFailed"] = function()
            vim.notify("ESLint failed to start", vim.log.levels.WARN)
            return {}
        end,
        ["eslint/noLibrary"] = function()
            vim.notify("ESLint isn't installed in this project (npm install?)", vim.log.levels.WARN)
            return {}
        end,
    },
}
