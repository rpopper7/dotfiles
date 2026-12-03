-- like VS Code: a newly opened file is a preview (italic tab) that the next one replaces, until you edit,
-- save or double-click it
local preview -- the preview file's buffer

local function redraw()
    vim.cmd("redrawstatus!")
end

local function keep(buf) -- turn the preview into a normal tab
    if buf == preview and vim.api.nvim_buf_is_valid(buf) then
        vim.b[buf].preview = false
        preview = nil
        redraw()
    end
end

local function opened(buf)
    if not vim.api.nvim_buf_is_valid(buf) or vim.b[buf].seen then
        return
    end
    if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "" then
        return -- sidebar, help, empty page...
    end
    vim.b[buf].seen = true
    local old = preview
    if old and vim.api.nvim_buf_is_valid(old) then
        if vim.bo[old].modified or #vim.fn.win_findbuf(old) > 0 then
            keep(old) -- still on screen in a split, so leave it open
        else
            vim.api.nvim_buf_delete(old, {})
        end
    end
    preview = buf
    vim.b[buf].preview = true
    redraw()
end

vim.api.nvim_create_autocmd("VimEnter", { -- files named on the command line are normal tabs
    callback = function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            vim.b[buf].seen = true
        end
        vim.api.nvim_create_autocmd("BufWinEnter", {
            callback = function(args)
                vim.schedule(function() -- after plugins have set up their own windows
                    opened(args.buf)
                end)
            end,
        })
    end,
})

vim.api.nvim_create_autocmd({ "BufModifiedSet", "BufWritePost" }, {
    callback = function(args)
        if args.event == "BufWritePost" or vim.bo[args.buf].modified then
            vim.schedule(function()
                keep(args.buf)
            end)
        end
    end,
})

vim.keymap.set({ "n", "i", "v" }, "<2-LeftMouse>", function() -- double-click its tab or its row in the sidebar
    local pos = vim.fn.getmousepos()
    if pos.winid ~= 0 then
        local buf = vim.api.nvim_win_get_buf(pos.winid)
        local on_tabs = pos.winrow == 1 and vim.wo[pos.winid].winbar ~= ""
        if on_tabs or vim.bo[buf].filetype == "neo-tree" then
            vim.schedule(function()
                keep(preview)
            end)
        end
    end
    return "<2-LeftMouse>" -- elsewhere it selects the word as usual
end, { expr = true })
