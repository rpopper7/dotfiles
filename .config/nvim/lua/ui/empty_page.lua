-- after the last file closes, shows the dashboard at a Git project's root, otherwise the folder list
-- runs only after a file closes, so New File's blank page stays
local windows = require("util.windows")

local function replace_empty_page(args)
    if not vim.bo[args.buf].buflisted then
        return -- a plugin's hidden buffer, not a file
    end
    vim.schedule(function()
        local buf = vim.api.nvim_get_current_buf()
        if vim.api.nvim_buf_get_name(buf) ~= "" or not windows.is_empty_page(buf) then
            return
        end
        if vim.uv.fs_stat(vim.fn.getcwd() .. "/.git") then
            Snacks.dashboard.open({ win = vim.api.nvim_get_current_win(), buf = buf }) -- reuses the empty page
            return
        end
        require("oil").open(vim.fn.getcwd(), nil, function()
            -- the empty page is hidden now, delete it so it leaves the buffer line
            if vim.api.nvim_buf_is_valid(buf) and windows.is_empty_page(buf) then
                pcall(vim.api.nvim_buf_delete, buf, {})
            end
        end)
    end)
end

vim.api.nvim_create_autocmd("BufDelete", {
    group = vim.api.nvim_create_augroup("empty_page", {}),
    callback = replace_empty_page,
})
