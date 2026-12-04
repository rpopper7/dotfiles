-- closing a file tab: keeps the window open, and asks first if unsaved
local M = {}

function M.close(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    local remove = require("mini.bufremove")
    local win = vim.api.nvim_get_current_win()
    local shown_elsewhere = #vim.fn.win_findbuf(buf) > (vim.api.nvim_win_get_buf(win) == buf and 1 or 0)
    if vim.api.nvim_win_get_buf(win) == buf and shown_elsewhere then
        remove.unshow_in_window(win) -- still open in another split: only leave this one
        return
    elseif not vim.bo[buf].modified then
        remove.delete(buf)
        return
    end
    -- unsaved: show the file first, so Cancel leaves you on it, like VS Code
    if vim.api.nvim_win_get_buf(win) ~= buf then
        vim.api.nvim_win_set_buf(win, buf)
    end

    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
    local buttons = {
        {
            label = "Don't Save",
            key = "d",
            run = function()
                remove.delete(buf, true)
            end,
        },
        { label = "Cancel", key = "c" },
    }
    if name ~= "" then -- a file with no name has nowhere to save to
        table.insert(buttons, 1, {
            label = "Save",
            key = "s",
            default = true,
            run = function()
                local ok, err = pcall(vim.api.nvim_buf_call, buf, vim.cmd.write)
                if ok then
                    remove.delete(buf)
                else
                    vim.notify(err, vim.log.levels.ERROR)
                end
            end,
        })
    end
    require("ui.confirm").ask({ { name ~= "" and name or "This file", "Title" }, { " has unsaved changes" } }, buttons)
end

-- tab clicks run in the split that was current so switch to the one clicked first
-- only for a real click, close is also called from keys
function M.in_clicked_split(action)
    return function(buf)
        local win = vim.fn.getmousepos().winid
        if win ~= 0 and require("ui.mouse").clicking() then
            vim.api.nvim_set_current_win(win)
        end
        action(buf)
    end
end

return M
