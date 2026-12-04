-- what kind of window is this? a file or the sidebar
local M = {}

-- nil once the window has closed
local function buf_of(win)
    win = win or 0
    return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) or nil
end

-- a file's window, not the sidebar, help, or a plugin's
function M.is_file(win)
    local buf = buf_of(win)
    return buf ~= nil and vim.bo[buf].buftype == ""
end

-- the window is the sidebar window
function M.is_sidebar(win)
    local buf = buf_of(win)
    return buf ~= nil and vim.bo[buf].filetype == "neo-tree"
end

-- the file windows in a tab, current tab by default
function M.files(tab)
    return vim.tbl_filter(M.is_file, vim.api.nvim_tabpage_list_wins(tab or 0))
end

-- a tab codediff opened, marked in codediff.lua
function M.is_diff_tab(tab)
    return vim.t[tab or 0].codediff == true
end

return M
