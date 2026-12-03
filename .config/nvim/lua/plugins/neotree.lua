-- the top folder shows just its name, like VS Code ("dotfiles", not the whole path)
local function name(config, node, state)
    local result = require("neo-tree.sources.common.components").name(config, node, state)
    if node:get_depth() == 1 then
        result.text = vim.fn.fnamemodify(node.path, ":t")
    end
    return result
end

local current_file -- the file open in the editor; its row in the sidebar is highlighted and bold, like VS Code
local current_ns = vim.api.nvim_create_namespace("neotree_current_file")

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
        -- highlight the open file's row each time the sidebar is drawn, so it's always on the right row
        vim.api.nvim_set_decoration_provider(current_ns, {
            on_win = function(_, _, buf)
                return vim.bo[buf].filetype == "neo-tree"
            end,
            on_line = function(_, _, buf, row)
                local state = require("neo-tree.sources.manager").get_state(vim.b[buf].neo_tree_source)
                local node = state.tree and state.tree:get_node(row + 1)
                if node and node.path == current_file then
                    local opts = { end_row = row + 1, hl_group = "NeoTreeCurrentFile", hl_eol = true, ephemeral = true }
                    vim.api.nvim_buf_set_extmark(buf, current_ns, row, 0, opts)
                end
            end,
        })
        vim.api.nvim_create_autocmd("BufEnter", {
            callback = function(args)
                if vim.bo[args.buf].buftype == "" then
                    current_file = vim.api.nvim_buf_get_name(args.buf)
                    for _, win in ipairs(vim.api.nvim_list_wins()) do -- move the highlight now
                        if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" then
                            vim.api.nvim__redraw({ win = win, valid = false })
                        end
                    end
                end
            end,
        })
        -- cursor row only while in the sidebar, like VS Code, so it doesn't cover the open file's highlight
        vim.api.nvim_create_autocmd({ "WinEnter", "WinLeave" }, {
            callback = function(args)
                if vim.bo[args.buf].filetype == "neo-tree" then
                    vim.wo.cursorline = args.event == "WinEnter"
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
            { -- ignore options.lua's scroll margins: scroll the list normally, and don't slide sideways on long names
                event = "neo_tree_window_after_open",
                handler = function(args)
                    vim.wo[args.winid].scrolloff = 0
                    vim.wo[args.winid].sidescrolloff = 0
                    vim.wo[args.winid].cursorline = args.winid == vim.api.nvim_get_current_win() -- see WinEnter below
                end,
            },
        },
        window = {
            width = function()
                return vim.g.NEOTREE_WIDTH or 40
            end,
            mappings = { -- one click opens a folder or file, like VS Code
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
                { source = "buffers", display_name = "\u{f15b} Open Files" },
                { source = "git_status", display_name = "\u{e725} Git" },
            },
        },
        default_component_configs = {
            icon = { -- folders show VS Code's arrows instead of folder icons (same chevrons as the fold arrows)
                folder_closed = "\u{eab6}",
                folder_open = "\u{eab4}",
                folder_empty = "\u{eab6}",
                folder_empty_open = "\u{eab4}",
            },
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
            components = { name = name },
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
        buffers = { components = { name = name } },
        filesystem = {
            components = { name = name },
            follow_current_file = { enabled = true }, -- highlight the open file in the tree
            filtered_items = { hide_dotfiles = false, never_show = { ".git" } }, -- show dotfiles, like VS Code
        },
    },
}
