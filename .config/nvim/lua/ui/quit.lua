-- quits nvim instead of leaving the sidebar alone on screen, asking first if anything's unsaved
local wins = require("util.wins")
local group = vim.api.nvim_create_augroup("quit", {})

-- :q in the sidebar quits when all that's left is the empty page
vim.api.nvim_create_autocmd("QuitPre", {
    group = group,
    callback = function()
        if not wins.is_sidebar() then
            return
        end
        local others = wins.others(vim.api.nvim_get_current_win())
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

-- :q on the last file quits too; neo-tree's close_if_last_window only warns about unsaved files
vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
        local closing_win = tonumber(args.match)
        if not closing_win or wins.is_popup(closing_win) then
            return
        end
        local others = wins.others(closing_win)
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
            vim.api.nvim_win_set_width(sidebar, wins.sidebar_width())
            vim.api.nvim_set_current_buf(unsaved[1])
            require("ui.confirm").ask_unsaved(unsaved, vim.cmd.qall, function()
                vim.cmd("qall!")
            end)
        end)
    end,
})
