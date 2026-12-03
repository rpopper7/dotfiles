-- JSON: errors, plus completion and checks for package.json and tsconfig.json
return {
    cmd = { "vscode-json-language-server", "--stdio" },
    filetypes = { "json", "jsonc" },
    root_markers = { ".git" },
    settings = {
        json = {
            validate = { enable = true },
            schemas = { -- what each file is allowed to contain, from schemastore.org
                { fileMatch = { "package.json" }, url = "https://json.schemastore.org/package.json" },
                { fileMatch = { "tsconfig*.json" }, url = "https://json.schemastore.org/tsconfig.json" },
            },
        },
    },
}
