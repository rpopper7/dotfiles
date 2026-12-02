return {
    -- file sidebar like VS Code's, with tabs for files, open files and Git changes
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    lazy = false, -- neo-tree loads its own parts when needed
    init = function()
        -- open the sidebar (cursor stays in the file) when nvim starts on a file in a Git repo
        vim.api.nvim_create_autocmd("VimEnter", {
            callback = function()
                local file = vim.api.nvim_buf_get_name(0)
                if vim.fn.argc() == 1 and vim.fn.filereadable(file) == 1 and vim.fs.root(file, ".git") then
                    vim.cmd("Neotree show")
                end
            end,
        })
        -- remember the width after dragging the sidebar's edge, also after nvim restarts
        vim.api.nvim_create_autocmd("WinResized", {
            callback = function()
                for _, win in ipairs(vim.v.event.windows) do
                    local width = vim.api.nvim_win_get_width(win)
                    -- skip full width: the sidebar fills the screen for a moment when the last file closes
                    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" and width < vim.o.columns then
                        vim.g.NEOTREE_WIDTH = width -- all caps: nvim saves it on exit
                    end
                end
            end,
        })
    end,
    keys = {
        { "<leader>e", "<Cmd>Neotree toggle<CR>", desc = "File sidebar" },
        { "<leader>gs", "<Cmd>Neotree git_status<CR>", desc = "Changed files" },
    },
    opts = {
        close_if_last_window = true, -- quit nvim instead of leaving only the sidebar
        event_handlers = {
            { -- scroll the file list normally, ignoring options.lua's scrolloff
                event = "neo_tree_window_after_open",
                handler = function(args)
                    vim.wo[args.winid].scrolloff = 0
                end,
            },
        },
        window = {
            width = function()
                return vim.g.NEOTREE_WIDTH or 40
            end,
        },
        source_selector = {
            winbar = true, -- clickable tabs at the top
            content_layout = "center",
            separator = { left = "", right = "" }, -- no divider bars
            sources = { -- Nerd Font icons: folder, file, Git branch
                { source = "filesystem", display_name = "\u{f07b} Files" },
                { source = "buffers", display_name = "\u{f15b} Open Files" },
                { source = "git_status", display_name = "\u{e725} Git" },
            },
        },
        default_component_configs = {
            git_status = {
                symbols = { -- VS Code's letters; empty hides the extra staged/unstaged icon
                    added = "A",
                    modified = "M",
                    deleted = "D",
                    renamed = "R",
                    untracked = "U",
                    conflict = "!",
                    ignored = "",
                    unstaged = "",
                    staged = "",
                },
            },
        },
        git_status = {
            commands = {
                -- opening a file from the Git tab also shows its changes inline (minidiff.lua)
                open = function(state)
                    require("neo-tree.sources.common.commands").open(state)
                    vim.schedule(function() -- after mini.diff starts tracking the file
                        local diff = require("mini.diff")
                        local data = diff.get_buf_data(0) -- nil if a folder was opened
                        if data and not data.overlay then
                            diff.toggle_overlay(0)
                        end
                    end)
                end,
            },
        },
        filesystem = {
            follow_current_file = { enabled = true }, -- highlight the open file in the tree
            filtered_items = { hide_dotfiles = false, never_show = { ".git" } }, -- show dotfiles, like VS Code
        },
    },
}
