-- quits nvim instead of leaving the sidebar alone on screen, asking first if anything's unsaved
local windows = require("util.windows")
local group = vim.api.nvim_create_augroup("neo_tree_quit", {})

-- files with changes that would stop Neovim from quitting
local function unsaved_files()
    return vim.tbl_filter(function(buf)
        return vim.bo[buf].modified and vim.bo[buf].buftype == ""
    end, vim.api.nvim_list_bufs())
end

-- :q in the sidebar quits when all that's left is the empty page
vim.api.nvim_create_autocmd("QuitPre", {
    group = group,
    callback = function()
        if not windows.is_sidebar() then
            return
        end
        local others = windows.others()
        local only_empty_page = vim.iter(others):all(function(win)
            return windows.is_empty_page(vim.api.nvim_win_get_buf(win))
        end)
        -- with unsaved files the quit fails, so keep the empty page or the sidebar would be left alone
        if not only_empty_page or #unsaved_files() > 0 then
            return
        end
        for _, win in ipairs(others) do
            vim.api.nvim_win_close(win, false)
        end
    end,
})

-- :q on the last file quits too, asking to save first (neo-tree's close_if_last_window doesn't ask)
vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
        local closing_win = tonumber(args.match)
        if not closing_win or windows.is_popup(closing_win) then
            return
        end
        local others = windows.others(closing_win)
        if #others ~= 1 or not windows.is_sidebar(others[1]) then
            return
        end
        local sidebar = others[1]
        vim.schedule(function()
            if not vim.api.nvim_win_is_valid(sidebar) then
                return
            end
            vim.api.nvim_set_current_win(sidebar)
            local unsaved = unsaved_files()
            if #unsaved == 0 or #vim.api.nvim_list_tabpages() > 1 then
                vim.cmd.quit() -- nvim, or just this tab if there are others
                return
            end
            -- bring the file back beside the sidebar, then ask
            vim.cmd("rightbelow vsplit")
            vim.api.nvim_win_set_width(sidebar, require("plugins.neo_tree.sidebar").width())
            vim.api.nvim_set_current_buf(unsaved[1])
            require("ui.save_popup").ask_unsaved(unsaved, vim.cmd.qall, function()
                vim.cmd("qall!")
            end)
        end)
    end,
})
