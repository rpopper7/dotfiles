-- a newly opened file is a preview (italic tab) that the next one replaces, until you edit,
-- save or double-click it
local preview -- the preview file's buffer

local function redraw()
    vim.cmd("redrawstatus!")
end

local function keep(buf) -- turn the preview into a normal tab
    if buf and buf == preview and vim.api.nvim_buf_is_valid(buf) then -- nil: no file is in preview
        vim.b[buf].preview = false
        preview = nil
        redraw()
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
            keep(old) -- still on screen in a split, so leave it open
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

local function in_sidebar(pos) -- is the mouse over the sidebar?
    return pos.winid ~= 0 and vim.bo[vim.api.nvim_win_get_buf(pos.winid)].filetype == "neo-tree"
end

vim.keymap.set({ "n", "i", "v" }, "<2-LeftMouse>", function() -- double-click its tab or its row in the sidebar
    local pos = vim.fn.getmousepos()
    if require("config.filetabs").mouse_on_tabs(pos) or in_sidebar(pos) then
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
