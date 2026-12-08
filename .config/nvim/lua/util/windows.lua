-- what kind a window is (a file, the sidebar) and finding windows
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

-- a tab codediff opened, marked in codediff.lua
function M.is_diff_tab(tab)
    return vim.t[tab or 0].codediff == true
end

-- FINDING WINDOWS
-- the file windows in a tab
function M.files(tab)
    return vim.tbl_filter(M.is_file, vim.api.nvim_tabpage_list_wins(tab or 0))
end

return M
