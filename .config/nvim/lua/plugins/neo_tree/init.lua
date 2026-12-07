local sidebar = require("plugins.neo_tree.sidebar")
local windows = require("util.windows")

-- the top folder shows just its name, not the whole path
local function root_name_component(config, node, state)
    local result = require("neo-tree.sources.common.components").name(config, node, state)
    if node:get_depth() == 1 then
        result.text = vim.fn.fnamemodify(node.path, ":t")
    end
    return result
end

-- opening a file from the Git tab also opens its diff (codediff.lua)
local function open_with_diff(state)
    require("neo-tree.sources.common.commands").open(state)
    vim.schedule(function() -- after the file has opened, skipping folders and new files
        vim.cmd("GitChanges!")
    end)
end

-- in a diff tab (from the Git tab), close it and open the file in the main tab instead
local function open_in_main_tab(state)
    local node = state.tree:get_node()
    if not (windows.is_diff_tab() and node.type == "file") then
        return require("neo-tree.sources.filesystem.commands").open(state)
    end
    local diff_tab = vim.api.nvim_tabpage_get_number(0)
    vim.cmd.tabprevious() -- close it from outside: closing from inside leaves its sidebar alone, which quits
    -- that tab's sidebar may still be on Git: switch it first, so a redraw on the way never shows Git
    vim.cmd("Neotree filesystem show")
    vim.cmd.tabclose(diff_tab)
    local file_win = windows.files()[1]
    if file_win then
        vim.api.nvim_set_current_win(file_win)
    end
    -- only open it if it isn't open already: :edit would reload it, and the reload redraws mid-way
    if vim.fn.bufnr(node.path) ~= vim.api.nvim_get_current_buf() then
        vim.cmd.edit(vim.fn.fnameescape(node.path))
    end
end

return {
    -- file sidebar with tabs for files, open files and Git changes
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    lazy = false, -- neo-tree loads its own parts when needed
    init = function()
        sidebar.setup()
    end,
    keys = {
        { "<leader>e", "<Cmd>Neotree toggle<CR>", desc = "File sidebar" },
        { "<leader>gs", "<Cmd>Neotree git_status<CR>", desc = "Changed files" },
    },
    opts = {
        close_if_last_window = false, -- neo-tree would quit without asking to save, :q in the sidebar quits instead
        event_handlers = {
            {
                event = "neo_tree_window_after_open",
                handler = function(args)
                    sidebar.on_open(args.winid, args.position)
                end,
            },
            {
                event = "file_opened", -- picking a file from the full window list brings the sidebar back
                handler = function()
                    vim.schedule(function()
                        vim.cmd("Neotree show")
                    end)
                end,
            },
        },
        window = {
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
                symbols = { -- one letter per kind of change, and empty ones hide the extra staged/unstaged icon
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
            components = { name = root_name_component },
            commands = { open = open_with_diff },
        },
        buffers = { components = { name = root_name_component } },
        filesystem = {
            components = { name = root_name_component },
            commands = { open = open_in_main_tab },
            hijack_netrw_behavior = "open_current", -- a folder opens as a file list filling the window, like Vim's own
            follow_current_file = { enabled = true }, -- expand folders down to the open file
            use_libuv_file_watcher = true, -- show new, renamed and deleted files right away, also ones Claude makes
            filtered_items = { hide_dotfiles = false, never_show = { ".git" } }, -- show dotfiles, hide the .git folder
        },
    },
}
