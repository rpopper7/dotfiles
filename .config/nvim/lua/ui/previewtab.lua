-- a newly opened file is a preview (italic tab) that the next one replaces
-- until you edit, save or double-click it
local group = vim.api.nvim_create_augroup("previewtab", {})
local preview -- the preview file's buffer

-- is the mouse over the sidebar? 
local function in_sidebar(pos)
    return pos.winid ~= 0 and vim.bo[vim.api.nvim_win_get_buf(pos.winid)].filetype == "neo-tree"
end

-- turn the preview into a normal tab
local function keep(buf)
    if buf == preview and vim.api.nvim_buf_is_valid(buf) then
        vim.b[buf].preview = false
        preview = nil
        vim.cmd.redrawstatus({ bang = true })
    end
end

local function opened(buf)
    if not vim.api.nvim_buf_is_valid(buf) or vim.b[buf].seen then
        return
    end
    if vim.b[buf].replaced then -- an earlier preview you went back to: give it its tab again
        vim.b[buf].replaced = nil
        vim.bo[buf].buflisted = true
    end
    if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "" then
        return -- sidebar, help, empty page...
    end
    vim.b[buf].seen = true
    local old = preview
    if old and vim.api.nvim_buf_is_valid(old) then
        if vim.bo[old].modified or #vim.fn.win_findbuf(old) > 0 then
            keep(old) -- edited, or still on screen in a split
        else
            -- hide its tab but keep the buffer, so <C-o> and <C-^> can still go back to it
            vim.bo[old].buflisted = false
            vim.b[old].preview = false
            vim.b[old].seen = false
            vim.b[old].replaced = true
        end
    end
    preview = buf
    vim.b[buf].preview = true
    vim.cmd.redrawstatus({ bang = true })
end

vim.api.nvim_create_autocmd("VimEnter", { -- files named on the command line are normal tabs
    group = group,
    callback = function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            vim.b[buf].seen = true
        end
        vim.api.nvim_create_autocmd("BufWinEnter", {
            group = group,
            callback = function(args)
                vim.schedule(function() -- after plugins have set up their own windows
                    opened(args.buf)
                end)
            end,
        })
    end,
})

vim.api.nvim_create_autocmd({ "BufModifiedSet", "BufWritePost" }, {
    group = group,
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
    if require("ui.filetabs").mouse_on_tabs(pos) or in_sidebar(pos) then
        vim.schedule(function()
            keep(vim.api.nvim_get_current_buf()) -- the file whose tab or row you clicked
        end)
    end
    -- in the sidebar the first click already opened the file: do nothing, so the cursor stays in the file
    -- elsewhere it selects the word as usual
    return in_sidebar(pos) and "" or "<2-LeftMouse>"
end, { expr = true })
vim.keymap.set({ "n", "i", "v" }, "<2-LeftRelease>", function() -- its release would select a word in the file
    return in_sidebar(vim.fn.getmousepos()) and "" or "<2-LeftRelease>"
end, { expr = true })
