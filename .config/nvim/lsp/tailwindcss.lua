-- Tailwind: class name completion, color squares, hover shows the CSS a class makes
return {
    cmd = { "tailwindcss-language-server", "--stdio" },
    filetypes = { "html", "css", "javascript", "javascriptreact", "typescript", "typescriptreact" },
    -- Tailwind v4 has no tailwind.config, so postcss.config or the repo root marks the project
    root_markers = {
        { "tailwind.config.js", "tailwind.config.ts", "postcss.config.js", "postcss.config.mjs" },
        ".git",
    },
    workspace_required = true, -- only start inside a project, not for loose files
    capabilities = { -- lets it notice when CSS files change
        workspace = { didChangeWatchedFiles = { dynamicRegistration = true } },
    },
}
