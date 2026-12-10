-- the file sidebar, and how its window looks and acts on top of neo-tree
local cursor = require("util.cursor")
local windows = require("util.windows")
local group -- made in setup_sidebar, so a reload replaces the autocmds instead of adding more

-- OPEN FILE HIGHLIGHT
-- the open file's row in the sidebar is highlighted and bold
-- drawn each time the sidebar is, so it's always on the right row
local open_file
local open_file_ns = vim.api.nvim_create_namespace("neo_tree_open_file")
local drawn_state -- neo-tree's state for the sidebar being drawn
local function highlight_open_file()
    vim.api.nvim_set_decoration_provider(open_file_ns, {
        on_win = function(_, win)
            -- nil until neo-tree has finished setting up the window: skip drawing until then
            drawn_state = windows.is_sidebar(win) and require("neo-tree.sources.manager").get_state_for_window(win)
                or nil
            return drawn_state ~= nil
        end,
        on_range = function(_, _, buf, first_row, _, last_row)
            for row = first_row, last_row do -- can include one row past the range, harmless here
                local node = drawn_state.tree and drawn_state.tree:get_node(row + 1)
                if node and node.path == open_file then
                    local opts = { end_row = row + 1, hl_group = "NeoTreeCurrentFile", hl_eol = true, ephemeral = true }
                    vim.api.nvim_buf_set_extmark(buf, open_file_ns, row, 0, opts)
                end
            end
        end,
    })
    vim.api.nvim_create_autocmd("BufEnter", {
        group = group,
        callback = function(args)
            if vim.bo[args.buf].buftype == "" then
                open_file = vim.api.nvim_buf_get_name(args.buf)
                -- nvim__redraw is internal (the __) but there's no public way to redraw one window
                -- if a Neovim update breaks it :h news will say, and :redraw! is the fallback
                for _, win in ipairs(vim.api.nvim_list_wins()) do -- move the highlight now
                    if windows.is_sidebar(win) then
                        vim.api.nvim__redraw({ win = win, valid = false, flush = false }) -- with the next screen update
                    end
                end
            end
        end,
    })
end

-- HOVER
-- the mouse moves the cursor, so hovering and the arrow keys select the same row
local hovered = function() end -- the sidebar under the mouse and its line, set by hover_moves_cursor
local function hover_moves_cursor()
    hovered = require("util.mouse").hover_selects_row("neo_tree_hover", windows.is_sidebar, function(win, line)
        if line then
            vim.api.nvim_win_set_cursor(win, { line, 0 })
        end
        vim.wo[win][0].cursorline = line ~= nil or win == vim.api.nvim_get_current_win()
    end)
end

-- FOCUS STYLE
-- while you're in the sidebar or the mouse is over it, its cursor row shows where you are
-- the row goes when you leave, so it doesn't cover the open file's highlight
local function style_focus_on(win, focused)
    vim.wo[win][0].cursorline = focused or win == hovered()
    cursor.hide(focused)
end
local function style_focus()
    vim.api.nvim_create_autocmd({ "WinEnter", "WinLeave" }, {
        group = group,
        callback = function(args)
            if windows.is_sidebar() then
                style_focus_on(vim.api.nvim_get_current_win(), args.event == "WinEnter")
                if args.event == "WinEnter" then
                    vim.cmd.stopinsert() -- clicking in from a file while typing stops typing
                end
            end
        end,
    })
end

-- WIDTH
-- remember the width after dragging the sidebar's edge, also after nvim restarts
local function remember_width()
    vim.api.nvim_create_autocmd("WinResized", {
        group = group,
        callback = function()
            for _, win in ipairs(vim.v.event.windows) do
                local width = vim.api.nvim_win_get_width(win)
                -- skip full width: the sidebar fills the screen for a moment when last file closes
                if windows.is_sidebar(win) and width < vim.o.columns then
                    vim.g.NEOTREE_WIDTH = width -- all caps: nvim saves it on exit
                end
            end
        end,
    })
end

local function setup_sidebar()
    group = vim.api.nvim_create_augroup("neo_tree_sidebar", {})
    highlight_open_file()
    hover_moves_cursor()
    style_focus()
    remember_width()
end

local function on_sidebar_open(win)
    -- ignore options.lua's scroll margins: scroll the list normally, don't slide sideways on long names
    vim.wo[win].scrolloff = 0
    vim.wo[win].sidescrolloff = 0
    vim.api.nvim_win_resize(win, vim.g.NEOTREE_WIDTH or 40, -1) -- the width you last dragged it to
    -- WinEnter came before the window was the sidebar, so style it now
    style_focus_on(win, win == vim.api.nvim_get_current_win())
end

-- OPENING ITEMS
-- the top folder shows just its name, not the whole path
local function root_name_component(config, node, state)
    local result = require("neo-tree.sources.common.components").name(config, node, state)
    if node:get_depth() == 1 then
        result.text = vim.fn.fnamemodify(node.path, ":t")
    end
    return result
end

-- one click opens a folder or file
-- like VS Code, a clicked file shows beside the sidebar and the arrow keys keep moving through the list
-- not on the Git tab, where the file opens its diff in a new tab
local function open_clicked(state)
    local pos = vim.fn.getmousepos()
    if pos.winid ~= state.winid or pos.line ~= vim.fn.line(".") then
        return -- the tabs, not an item
    end
    local node, sidebar_win = state.tree:get_node(), state.winid
    state.commands.open(state)
    if node.type == "file" and state.name ~= "git_status" then
        vim.schedule(function()
            -- gone after a click in a diff tab, which closes it and goes to the file in the main tab
            if vim.api.nvim_win_is_valid(sidebar_win) then
                vim.api.nvim_set_current_win(sidebar_win)
            end
        end)
    end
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
    dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-mini/mini.icons" },
    lazy = false, -- neo-tree loads its own parts when needed
    init = setup_sidebar,
    keys = {
        { "<leader>e", "<Cmd>Neotree toggle<CR>", desc = "File sidebar" },
        { "<leader>gs", "<Cmd>Neotree git_status<CR>", desc = "Changed files in sidebar" },
    },
    opts = {
        close_if_last_window = false, -- neo-tree would quit without asking to save, :q in the sidebar quits instead
        trash = vim.fn.has("mac") == 1 and { command = { "trash" } } or nil, -- macOS's trash doesn't accept the -- neo-tree adds
        event_handlers = {
            {
                event = "neo_tree_window_after_open",
                handler = function(args)
                    on_sidebar_open(args.winid)
                end,
            },
        },
        window = {
            mappings = {
                ["<LeftRelease>"] = open_clicked,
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
                default = "\u{f0214}", -- plain file icon for sockets and other non-files, instead of *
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
            hijack_netrw_behavior = "disabled", -- oil.lua opens folders
            follow_current_file = { enabled = true }, -- expand folders down to the open file
            use_libuv_file_watcher = true, -- show new, renamed and deleted files right away, also ones Claude makes
            filtered_items = {
                hide_dotfiles = false, -- show dotfiles
                never_show = { ".git" },
                hide_by_pattern = { "*.sock" }, -- sockets are running programs' connections, git can't see them to hide them
            },
        },
        renderers = { -- sockets drawn like files, otherwise they show as "socket: name" with no indent
            socket = { { "indent" }, { "icon" }, { "name" } },
        },
    },
}
