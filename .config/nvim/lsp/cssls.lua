-- CSS: errors, completion and hover docs for properties
return {
    cmd = { "vscode-css-language-server", "--stdio" },
    filetypes = { "css" },
    root_markers = { "package.json", ".git" },
    settings = {
        css = {
            validate = true,
            lint = { unknownAtRules = "ignore" }, -- Tailwind's @theme and @apply aren't plain CSS
        },
    },
}
