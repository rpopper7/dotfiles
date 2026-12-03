local window = require("plugins.neotree.window")

-- the top folder shows just its name, not the whole path
local function name(config, node, state)
    local result = require("neo-tree.sources.common.components").name(config, node, state)
    if node:get_depth() == 1 then
        result.text = vim.fn.fnamemodify(node.path, ":t")
    end
    return result
end

return {
    -- file sidebar with tabs for files, open files and Git changes
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    lazy = false, -- neo-tree loads its own parts when needed
    init = window.setup,
    keys = {
        { "<leader>e", "<Cmd>Neotree toggle<CR>", desc = "File sidebar" },
        { "<leader>gs", "<Cmd>Neotree git_status<CR>", desc = "Changed files" },
    },
    opts = {
        close_if_last_window = true, -- quit nvim instead of leaving only the sidebar
        trash = { command = vim.fn.has("mac") == 1 and { "trash" } or nil },
        event_handlers = {
            {
                event = "neo_tree_window_after_open",
                handler = function(args)
                    window.on_open(args.winid)
                end,
            },
        },
        window = {
            width = 40,
            mappings = { -- one click opens a folder or file
                ["<LeftRelease>"] = function(state)
                    local pos = vim.fn.getmousepos()
                    if pos.winid == state.winid and pos.line == vim.fn.line(".") then -- on an item, not the tabs
                        state.commands.open(state)
                    end
                end,
                ["<2-LeftMouse>"] = "none", -- a double click would toggle a folder twice
            },
        },
        source_selector = {
            winbar = true, -- clickable tabs at the top
            content_layout = "center",
            separator = { left = "", right = "" }, -- no divider bars
            sources = { -- Nerd Font icons: folder, file, Git branch
                { source = "filesystem", display_name = "\u{f07b} Files" },
                { source = "buffers", display_name = "\u{f15b} Open" },
                { source = "git_status", display_name = "\u{e725} Git" },
            },
        },
        default_component_configs = {
            icon = { -- folders show arrows instead of folder icons (same chevrons as the fold arrows)
                folder_closed = "\u{eab6}",
                folder_open = "\u{eab4}",
                folder_empty = "\u{eab6}",
                folder_empty_open = "\u{eab4}",
            },
            git_status = {
                symbols = { -- one letter per kind of change; empty hides the extra staged/unstaged icon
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
            components = { name = name },
            commands = {
                -- opening a file from the Git tab also opens its diff (codediff.lua)
                open = function(state)
                    require("neo-tree.sources.common.commands").open(state)
                    vim.schedule(function() -- after the file has opened; folders and new files are skipped
                        vim.cmd("GitChanges!")
                    end)
                end,
            },
        },
        buffers = { components = { name = name } },
        filesystem = {
            components = { name = name },
            commands = {
                -- in a diff tab (from the Git tab), close it and open the file in the main tab instead
                open = function(state)
                    local node = state.tree:get_node()
                    if not (vim.t.codediff and node.type == "file") then
                        return require("neo-tree.sources.filesystem.commands").open(state)
                    end
                    local diff_tab = vim.api.nvim_tabpage_get_number(0)
                    vim.cmd.tabprevious() -- close it from outside: closing from inside leaves its sidebar alone, which quits
                    vim.cmd.tabclose(diff_tab)
                    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                        if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" then -- a file window, not the sidebar
                            vim.api.nvim_set_current_win(win)
                            break
                        end
                    end
                    vim.cmd.edit(vim.fn.fnameescape(node.path))
                    vim.cmd("Neotree filesystem show") -- that tab's sidebar may still be on Git
                end,
            },
            follow_current_file = { enabled = true }, -- highlight the open file in the tree
            use_libuv_file_watcher = true, -- show new, renamed and deleted files right away, also ones Claude makes
            filtered_items = { hide_dotfiles = false, never_show = { ".git" } }, -- show dotfiles, hide the .git folder
        },
    },
}
