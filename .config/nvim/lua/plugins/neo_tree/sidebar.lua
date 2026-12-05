-- how the sidebar window looks and acts, on top of neo-tree
local windows = require("util.windows")
local M = {}
local group -- made in M.setup, so a reload replaces the autocmds instead of adding more

-- PARTS, each set up by M.setup

-- open the sidebar when nvim starts on a folder, or a file in a Git repo
-- during VimEnter, so it's on the first screen instead of a moment later
local function open_on_startup()
    vim.api.nvim_create_autocmd("VimEnter", {
        group = group,
        callback = function()
            local path = vim.api.nvim_buf_get_name(0)
            if vim.fn.argc() ~= 1 then
                return
            end
            if vim.fn.isdirectory(path) == 1 then
                vim.cmd("Neotree focus dir=" .. vim.fn.fnameescape(path))
            -- resolve: a stowed dotfile like ~/.zshrc links into the repo, but ~ itself isn't one
            elseif vim.fn.filereadable(path) == 1 and vim.fs.root(vim.fn.resolve(path), ".git") then
                vim.cmd("Neotree show")
            end
        end,
    })
end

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
        on_line = function(_, _, buf, row)
            local node = drawn_state.tree and drawn_state.tree:get_node(row + 1)
            if node and node.path == open_file then
                local opts = { end_row = row + 1, hl_group = "NeoTreeCurrentFile", hl_eol = true, ephemeral = true }
                vim.api.nvim_buf_set_extmark(buf, open_file_ns, row, 0, opts)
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

-- the row under the mouse is highlighted
local function highlight_hovered_row()
    local ns = vim.api.nvim_create_namespace("neo_tree_hover")
    local hovered = require("util.mouse").on_hover("neo_tree_hover", function(pos)
        -- below the list getmousepos still gives the last line, so check that line is where the mouse is
        if
            pos.winid ~= 0
            and windows.is_sidebar(pos.winid)
            and pos.line > 0
            and vim.fn.screenpos(pos.winid, pos.line, 1).row == pos.screenrow
        then
            return pos.winid, pos.line
        end
    end, function(win)
        vim.api.nvim__redraw({ win = win, valid = false }) -- internal, see highlight_open_file
    end)
    local hovered_row
    vim.api.nvim_set_decoration_provider(ns, {
        on_win = function(_, win)
            local hovered_win, row = hovered()
            hovered_row = row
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
end

-- while you're in the sidebar its cursor row shows where you are, instead of a text cursor over a letter
-- the row goes when you leave, so it doesn't cover the open file's highlight
local function style_focus_on(win, focused)
    vim.wo[win][0].cursorline = focused
    local hidden_cursor = "n-v-sm:NeoTreeHiddenCursor" -- see-through (catppuccin.lua), : commands still show it
    if focused then
        vim.opt.guicursor:append(hidden_cursor)
    else
        vim.opt.guicursor:remove(hidden_cursor)
    end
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

-- PUBLIC
-- the width you last dragged the sidebar to
function M.width()
    return vim.g.NEOTREE_WIDTH or 40
end

function M.setup()
    group = vim.api.nvim_create_augroup("neo_tree_sidebar", {})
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
    vim.api.nvim_win_set_width(win, M.width())
    -- WinEnter came before the window was the sidebar, so style it now
    style_focus_on(win, win == vim.api.nvim_get_current_win())
end

return M
