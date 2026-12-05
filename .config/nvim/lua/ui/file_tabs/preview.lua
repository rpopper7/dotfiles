-- a newly opened file is a preview (italic tab) that the next one replaces
-- until you edit, save or double-click it
local windows = require("util.windows")
local group = vim.api.nvim_create_augroup("file_tabs_preview", {})
local preview_buf
-- each file's flags: preview (its tab is the preview), seen (already opened, so never a preview again),
-- replaced (an old preview whose tab the next one took, kept so <C-o> can go back)

local function in_sidebar(pos)
    return pos.winid ~= 0 and windows.is_sidebar(pos.winid)
end

-- turn the preview into a normal tab
local function make_permanent(buf)
    if buf == preview_buf and vim.api.nvim_buf_is_valid(buf) then
        vim.b[buf].preview = false
        preview_buf = nil
        vim.cmd("redrawstatus!")
    end
end

-- hide its tab but keep the buffer, so <C-o> and <C-^> can still go back to it
local function hide_old_preview(buf)
    vim.bo[buf].buflisted = false
    vim.b[buf].preview = false
    vim.b[buf].seen = false
    vim.b[buf].replaced = true
end

local function preview_if_new(buf)
    if not vim.api.nvim_buf_is_valid(buf) or vim.b[buf].seen then
        return
    end
    if vim.b[buf].replaced then -- an earlier preview you went back to gets its tab again
        vim.b[buf].replaced = nil
        vim.bo[buf].buflisted = true
    end
    if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "" then
        return -- sidebar, help, empty page...
    end
    vim.b[buf].seen = true
    local old_preview = preview_buf
    if old_preview and vim.api.nvim_buf_is_valid(old_preview) then
        if vim.bo[old_preview].modified or #vim.fn.win_findbuf(old_preview) > 0 then
            make_permanent(old_preview) -- edited, or still on screen in a split
        else
            hide_old_preview(old_preview)
        end
    end
    preview_buf = buf
    vim.b[buf].preview = true
    vim.cmd("redrawstatus!")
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
                    preview_if_new(args.buf)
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
                make_permanent(args.buf)
            end)
        end
    end,
})

vim.keymap.set({ "n", "i", "v" }, "<2-LeftMouse>", function() -- double-click its tab or its row in the sidebar
    local pos = vim.fn.getmousepos()
    if require("ui.file_tabs.controls").mouse_on_tabs(pos) or in_sidebar(pos) then
        vim.schedule(function()
            make_permanent(vim.api.nvim_get_current_buf()) -- the file whose tab or row you clicked
        end)
    end
    -- in the sidebar the first click already opened the file, elsewhere a double-click selects a word as usual
    return in_sidebar(pos) and "" or "<2-LeftMouse>"
end, { expr = true })
vim.keymap.set({ "n", "i", "v" }, "<2-LeftRelease>", function() -- its release would select a word in the file
    return in_sidebar(vim.fn.getmousepos()) and "" or "<2-LeftRelease>"
end, { expr = true })
