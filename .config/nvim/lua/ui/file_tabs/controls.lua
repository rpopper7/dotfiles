-- the tab order, and switching, scrolling through and closing tabs
local windows = require("util.windows")
local M = {}

-- STATE
local last_scroll_switch = 0

-- HELPERS
-- scrolling over the tabs switches files, anywhere else scrolls as usual
local function scroll_tabs(key, step)
    return function()
        local pos = vim.fn.getmousepos()
        if not M.mouse_on_tabs(pos) then
            return key
        end
        if vim.uv.now() - last_scroll_switch > 150 then -- one swipe sends many scroll events
            last_scroll_switch = vim.uv.now()
            vim.schedule(function()
                vim.api.nvim_set_current_win(pos.winid)
                M.cycle(step)
            end)
        end
        return ""
    end
end

-- PUBLIC
-- open files in tab order: listed ones minus the empty page, the preview last
function M.open_files()
    local normal, preview = {}, {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buflisted and not windows.is_empty_page(buf) then
            table.insert(vim.b[buf].preview and preview or normal, buf)
        end
    end
    return vim.list_extend(normal, preview)
end

-- file windows have the tabs as their top bar, the sidebar has its own
function M.mouse_on_tabs(pos)
    return pos.winid ~= 0 and pos.winrow == 1 and windows.is_file(pos.winid) and vim.wo[pos.winid].winbar ~= ""
end

-- the next (step 1) or previous (step -1) tab's file, wrapping around
function M.cycle(step)
    local bufs = M.open_files()
    if #bufs == 0 or not windows.is_file() then
        return
    end
    local index = vim.fn.index(bufs, vim.api.nvim_get_current_buf()) -- from 0, -1 on the empty page
    vim.api.nvim_set_current_buf(bufs[index < 0 and 1 or (index + step) % #bufs + 1])
end

-- closing a tab keeps its window open, and asks first if unsaved
function M.close(buf)
    if not buf or buf == 0 then
        buf = vim.api.nvim_get_current_buf()
    end
    local bufremove = require("mini.bufremove")
    local win = vim.api.nvim_get_current_win()
    local shown_here = vim.api.nvim_win_get_buf(win) == buf
    if shown_here and #vim.fn.win_findbuf(buf) > 1 then
        return bufremove.unshow_in_window(win) -- still open in another window, only leave this one
    elseif not vim.bo[buf].modified then
        return bufremove.delete(buf)
    end
    if not shown_here then
        vim.api.nvim_win_set_buf(win, buf) -- show it first so Cancel leaves you on it, like VS Code
    end
    require("ui.save_popup").ask_unsaved({ buf }, function()
        bufremove.delete(buf)
    end, function()
        bufremove.delete(buf, true)
    end)
end

-- a click on a tab would run in the window you were in, so move to the clicked window first
function M.run_in_clicked_window(action, buf)
    local win = vim.fn.getmousepos().winid
    if win ~= 0 and require("util.mouse").clicking() then
        vim.api.nvim_set_current_win(win)
    end
    action(buf)
end

-- KEYS
vim.keymap.set("n", "<S-h>", function()
    M.cycle(-1)
end, { desc = "Previous tab" })
vim.keymap.set("n", "<S-l>", function()
    M.cycle(1)
end, { desc = "Next tab" })
vim.keymap.set("n", "<leader>x", M.close, { desc = "Close tab" })

-- macOS natural scrolling swaps left and right, so each wheel direction says which way it scrolls
for _, map in ipairs({
    { wheel = "<ScrollWheelUp>", scroll = "<ScrollWheelUp>", step = -1 },
    { wheel = "<ScrollWheelDown>", scroll = "<ScrollWheelDown>", step = 1 },
    { wheel = "<ScrollWheelLeft>", scroll = "<ScrollWheelRight>", step = 1 },
    { wheel = "<ScrollWheelRight>", scroll = "<ScrollWheelLeft>", step = -1 },
}) do
    vim.keymap.set({ "n", "i", "v" }, map.wheel, scroll_tabs(map.scroll, map.step), { expr = true })
end

-- AUTOCMDS
local group = vim.api.nvim_create_augroup("file_tabs", {})
vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, { -- a file opened or closed: redraw every tab bar
    group = group,
    callback = function()
        vim.schedule(function()
            vim.cmd("redrawstatus!")
        end)
    end,
})
-- the empty page has no tab, delete it once a file replaces it
vim.api.nvim_create_autocmd("BufHidden", {
    group = group,
    callback = function(args)
        if windows.is_empty_page(args.buf) then
            vim.schedule(function()
                pcall(vim.api.nvim_buf_delete, args.buf, {})
            end)
        end
    end,
})

return M
