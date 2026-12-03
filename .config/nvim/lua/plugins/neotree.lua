local function is_sidebar(win)
    return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree"
end

-- open the sidebar (cursor stays in the file) when nvim starts on a file in a Git repo
local function open_on_startup()
    vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
            local file = vim.api.nvim_buf_get_name(0)
            -- resolve: a stowed dotfile like ~/.zshrc links into the repo, but ~ itself isn't one
            if vim.fn.argc() == 1 and vim.fn.filereadable(file) == 1 and vim.fs.root(vim.fn.resolve(file), ".git") then
                vim.cmd("Neotree show")
            end
        end,
    })
end

-- the open file's row in the sidebar is highlighted and bold
-- drawn each time the sidebar is, so it's always on the right row
local current_file
local current_ns = vim.api.nvim_create_namespace("neotree_current_file")
local drawn_state -- neo-tree's state for the sidebar being drawn
local function highlight_open_file()
    vim.api.nvim_set_decoration_provider(current_ns, {
        on_win = function(_, win)
            -- nil until neo-tree has finished setting up the window: skip drawing until then
            drawn_state = is_sidebar(win) and require("neo-tree.sources.manager").get_state_for_window(win) or nil
            return drawn_state ~= nil
        end,
        on_line = function(_, _, buf, row)
            local node = drawn_state.tree and drawn_state.tree:get_node(row + 1)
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
                    if is_sidebar(win) then
                        vim.api.nvim__redraw({ win = win, valid = false })
                    end
                end
            end
        end,
    })
end

-- only show where you are while you're in the sidebar: the cursor row
-- so it doesn't cover the open file's highlight, no text cursor to cover a letter
-- NeoTreeHiddenCursor is fully see through with catppuccin.lua, : commands still show
local function sidebar_focused(win, focused)
    vim.wo[win][0].cursorline = focused
    local hidden = "n-v-sm:NeoTreeHiddenCursor"
    if focused then
        vim.opt.guicursor:append(hidden)
    else
        vim.opt.guicursor:remove(hidden)
    end
end
local function style_focus()
    vim.api.nvim_create_autocmd({ "WinEnter", "WinLeave" }, {
        callback = function(args)
            if vim.bo[args.buf].filetype == "neo-tree" then
                sidebar_focused(vim.api.nvim_get_current_win(), args.event == "WinEnter")
            end
        end,
    })
end

-- remember the width after dragging the sidebar's edge, also after nvim restarts
local function remember_width()
    vim.api.nvim_create_autocmd("WinResized", {
        callback = function()
            for _, win in ipairs(vim.v.event.windows) do
                local width = vim.api.nvim_win_get_width(win)
                -- skip full width: the sidebar fills the screen for a moment when last file closes
                if is_sidebar(win) and width < vim.o.columns then
                    vim.g.NEOTREE_WIDTH = width -- all caps: nvim saves it on exit
                end
            end
        end,
    })
end

-- the top folder shows just its name, not the whole path
local function name(config, node, state)
    local result = require("neo-tree.sources.common.components").name(config, node, state)
    if node:get_depth() == 1 then
        result.text = vim.fn.fnamemodify(node.path, ":t")
    end
    return result
end

-- right-click in the sidebar shows file actions, which press neo-tree's own keys (a, A, r, T)
-- everywhere else, the menu shows the usual items
local file_actions = { "New\\ File", "New\\ Folder", "Rename", "Move\\ to\\ Trash" }
local function right_click_menu()
    -- Neovim always shows divider lines, even disabled (blank rows in sidebar) so remove them
    vim.cmd([[
        aunmenu PopUp.-1-
        aunmenu PopUp.-2-
    ]])
    vim.cmd([[
        nmenu PopUp.New\ File a
        nmenu PopUp.New\ Folder A
        nmenu PopUp.Rename r
        nmenu PopUp.Move\ to\ Trash T
    ]])
    vim.api.nvim_create_autocmd("MenuPopup", { -- runs on each right-click, before the menu shows
        callback = function()
            local in_sidebar = vim.bo.filetype == "neo-tree"
            if in_sidebar then
                vim.cmd("amenu disable PopUp.*") -- hide all the text items
            else
                vim.cmd("amenu enable PopUp.*")
                -- let Neovim hide its own items again (like Go to definition when there's no language server)
                vim.api.nvim_exec_autocmds("MenuPopup", { group = "nvim.popupmenu" })
            end
            for _, item in ipairs(file_actions) do
                vim.cmd("nmenu " .. (in_sidebar and "enable" or "disable") .. " PopUp." .. item)
            end
        end,
    })
end

return {
    -- file sidebar with tabs for files, open files and Git changes
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-tree/nvim-web-devicons" },
    lazy = false, -- neo-tree loads its own parts when needed
    init = function()
        open_on_startup()
        highlight_open_file()
        style_focus()
        remember_width()
        right_click_menu()
    end,
    keys = {
        { "<leader>e", "<Cmd>Neotree toggle<CR>", desc = "File sidebar" },
        { "<leader>gs", "<Cmd>Neotree git_status<CR>", desc = "Changed files" },
    },
    opts = {
        close_if_last_window = true, -- quit nvim instead of leaving only the sidebar
        event_handlers = {
            {
                event = "neo_tree_window_after_open",
                handler = function(args)
                    -- ignore options.lua's scroll margins: scroll the list normally, don't slide sideways on long names
                    vim.wo[args.winid].scrolloff = 0
                    vim.wo[args.winid].sidescrolloff = 0
                    -- remember the last width you last dragged it to
                    vim.api.nvim_win_set_width(args.winid, vim.g.NEOTREE_WIDTH or 40)
                    -- WinEnter came before the window was the sidebar, so style it now
                    sidebar_focused(args.winid, args.winid == vim.api.nvim_get_current_win())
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
