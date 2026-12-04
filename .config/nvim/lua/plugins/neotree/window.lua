local wins = require("util.wins")
local group -- made in M.setup, so a reload replaces the autocmds instead of adding more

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

-- :q in the sidebar quits nvim when all that's left is the empty page, like close_if_last_window
local function quit_from_sidebar()
    vim.api.nvim_create_autocmd("QuitPre", {
        group = group,
        callback = function()
            if not wins.is_sidebar() then
                return
            end
            local others = vim.tbl_filter(function(win)
                return win ~= vim.api.nvim_get_current_win() and vim.api.nvim_win_get_config(win).relative == ""
            end, vim.api.nvim_tabpage_list_wins(0))
            for _, win in ipairs(others) do
                if not wins.is_empty_page(vim.api.nvim_win_get_buf(win)) then
                    return
                end
            end
            -- unsaved changes make the quit fail, so keep empty page or sidebar is left alone
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                if vim.bo[buf].modified then
                    return
                end
            end
            for _, win in ipairs(others) do
                vim.api.nvim_win_close(win, false)
            end
        end,
    })
end

-- :q on the last file quits nvim instead of leaving the sidebar alone, asking first if anything's unsaved
-- neo-tree's close_if_last_window does this but only warns about unsaved files
local function quit_with_last_file()
    vim.api.nvim_create_autocmd("WinClosed", {
        group = group,
        callback = function(args)
            local closing = tonumber(args.match)
            if not closing or vim.api.nvim_win_get_config(closing).relative ~= "" then
                return -- a popup closing
            end
            local others = vim.tbl_filter(function(win)
                return win ~= closing and vim.api.nvim_win_get_config(win).relative == ""
            end, vim.api.nvim_tabpage_list_wins(0))
            if #others ~= 1 or not wins.is_sidebar(others[1]) then
                return
            end
            local sidebar = others[1]
            vim.schedule(function()
                if not vim.api.nvim_win_is_valid(sidebar) then
                    return
                end
                vim.api.nvim_set_current_win(sidebar)
                local unsaved = vim.tbl_filter(function(buf)
                    return vim.bo[buf].buflisted and vim.bo[buf].modified
                end, vim.api.nvim_list_bufs())
                if #unsaved == 0 or #vim.api.nvim_list_tabpages() > 1 then
                    vim.cmd.quit() -- nvim, or just this tab if there are others
                    return
                end
                -- bring the file back beside the sidebar, then ask
                vim.cmd("rightbelow vsplit")
                vim.api.nvim_win_set_width(sidebar, vim.g.NEOTREE_WIDTH or 40)
                vim.api.nvim_set_current_buf(unsaved[1])
                local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(unsaved[1]), ":t")
                local question = #unsaved > 1 and { { #unsaved .. " files", "Title" }, { " have unsaved changes" } }
                    or { { name ~= "" and name or "This file", "Title" }, { " has unsaved changes" } }
                require("ui.confirm").ask(question, {
                    {
                        label = "Save",
                        key = "s",
                        default = true,
                        run = function()
                            local ok, err = pcall(vim.cmd.wall)
                            if ok then
                                vim.cmd.qall()
                            else
                                vim.notify(err, vim.log.levels.ERROR)
                            end
                        end,
                    },
                    {
                        label = "Don't Save",
                        key = "d",
                        run = function()
                            vim.cmd("qall!")
                        end,
                    },
                    { label = "Cancel", key = "c" }, -- the file stays open
                })
            end)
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
            drawn_state = wins.is_sidebar(win) and require("neo-tree.sources.manager").get_state_for_window(win) or nil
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
                    if wins.is_sidebar(win) then
                        vim.api.nvim__redraw({ win = win, valid = false, flush = false }) -- redraw with next screen update, not rn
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
    require("ui.mouse").on_move("neotree_hover", function(pos)
        -- below the list getmousepos still gives the last line, so check that line is where the mouse is
        local on_item = pos.winid ~= 0
            and wins.is_sidebar(pos.winid)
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
    end)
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
            if wins.is_sidebar() then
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
                if wins.is_sidebar(win) and width < vim.o.columns then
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
    quit_from_sidebar()
    quit_with_last_file()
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
