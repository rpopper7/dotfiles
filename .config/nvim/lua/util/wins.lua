-- what kind a window is (a file, the sidebar, a popup) and finding windows
-- each function uses the current window or tab when none is given
local M = {}

-- nil once the window has closed
local function buf_of(win)
    win = win or 0
    return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) or nil
end

-- KINDS OF WINDOWS
-- a file's window, not the sidebar, help, or a plugin's
function M.is_file(win)
    local buf = buf_of(win)
    return buf ~= nil and vim.bo[buf].buftype == ""
end

function M.is_sidebar(win)
    local buf = buf_of(win)
    return buf ~= nil and vim.bo[buf].filetype == "neo-tree"
end

-- a popup or other floating window
function M.is_popup(win)
    return vim.api.nvim_win_get_config(win or 0).relative ~= ""
end

-- the empty page from `nvim some-folder` or closing the last file - no tab, no line numbers
function M.is_empty_page(buf)
    local bo = vim.bo[buf]
    local name = vim.api.nvim_buf_get_name(buf)
    return bo.buflisted -- plugins' hidden buffers are unlisted
        and bo.buftype == ""
        and not bo.modified
        and vim.api.nvim_buf_line_count(buf) == 1
        and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
        and (name == "" or vim.fn.isdirectory(name) == 1) -- the folder from `nvim some-folder` before neotree takes it
end

-- a tab codediff opened, marked in codediff.lua
function M.is_diff_tab(tab)
    return vim.t[tab or 0].codediff == true
end

-- FINDING WINDOWS
-- the file windows in a tab, the current tab if not given
function M.files(tab)
    return vim.tbl_filter(M.is_file, vim.api.nvim_tabpage_list_wins(tab or 0))
end

-- the current tab's windows except popups and this one
function M.others(win)
    win = win or vim.api.nvim_get_current_win()
    return vim.tbl_filter(function(other)
        return other ~= win and not M.is_popup(other)
    end, vim.api.nvim_tabpage_list_wins(0))
end

-- the width you last dragged the sidebar to, saved by neotree/sidebar.lua
function M.sidebar_width()
    return vim.g.NEOTREE_WIDTH or 40
end

return M
