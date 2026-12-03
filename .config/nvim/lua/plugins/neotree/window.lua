local group -- made in M.setup, so a reload replaces the autocmds instead of adding more

local function is_sidebar(win)
    return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree"
end

-- open the sidebar (cursor stays in the file) when nvim starts on a file in a Git repo
local function open_on_startup()
    vim.api.nvim_create_autocmd("VimEnter", {
        group = group,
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
        group = group,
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

-- the row under the mouse is highlighted
local function highlight_hovered_row()
    local ns = vim.api.nvim_create_namespace("neotree_hover")
    local hovered_win, hovered_row
    vim.api.nvim_set_decoration_provider(ns, {
        on_win = function(_, win)
            return win == hovered_win
        end,
        on_line = function(_, _, buf, row)
            if row + 1 == hovered_row then
                local opts = { end_row = row + 1, hl_group = "NeoTreeHover", hl_eol = true, ephemeral = true }
                opts.priority = 4000 -- under the open file's highlight
                vim.api.nvim_buf_set_extmark(buf, ns, row, 0, opts)
            end
        end,
    })
    local mouse_move = vim.keycode("<MouseMove>") -- mousemoveevent is on in statuscolumn.lua
    vim.on_key(function(key)
        if key ~= mouse_move then
            return
        end
        local pos = vim.fn.getmousepos()
        -- below the list getmousepos still gives the last line, so check that line is where the mouse is
        local on_item = pos.winid ~= 0
            and is_sidebar(pos.winid)
            and pos.line > 0
            and vim.fn.screenpos(pos.winid, pos.line, 1).row == pos.screenrow
        local win = on_item and pos.winid or nil
        local row = on_item and pos.line or nil
        if win ~= hovered_win or row ~= hovered_row then
            local old = hovered_win
            hovered_win, hovered_row = win, row
            for _, w in pairs({ old, win }) do
                if vim.api.nvim_win_is_valid(w) then
                    vim.api.nvim__redraw({ win = w, valid = false })
                end
            end
        end
    end, ns)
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
        group = group,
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
        group = group,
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

local M = {}

function M.setup()
    group = vim.api.nvim_create_augroup("neotree_window", {})
    open_on_startup()
    highlight_open_file()
    highlight_hovered_row()
    style_focus()
    remember_width()
end

function M.on_open(win)
    -- ignore options.lua's scroll margins: scroll the list normally, don't slide sideways on long names
    vim.wo[win].scrolloff = 0
    vim.wo[win].sidescrolloff = 0
    vim.api.nvim_win_set_width(win, vim.g.NEOTREE_WIDTH or 40) -- saved by remember_width
    -- WinEnter came before the window was the sidebar, so style it now
    sidebar_focused(win, win == vim.api.nvim_get_current_win())
end

return M
