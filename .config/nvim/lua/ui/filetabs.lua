-- file tabs sit in each file window's top bar, so sidebar reaches the top
-- tabbar.lua draws the tabs, this file handles scrolling over them and the empty page
local wins = require("util.wins")
local M = {}
local group = vim.api.nvim_create_augroup("filetabs", {})

local TABS = "%{%v:lua.require'heirline'.eval_winbar()%}" -- what heirline puts in a file window's winbar

-- is the mouse over a file window's tabs? sidebar has a top bar too
function M.mouse_on_tabs(pos)
    return pos.winid ~= 0
        and pos.winrow == 1
        and vim.wo[pos.winid].winbar == TABS
end

vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, { -- update the tabs in every file window
    group = group,
    callback = function()
        vim.schedule(function()
            vim.cmd("redrawstatus!")
        end)
    end,
})
vim.api.nvim_create_autocmd("BufHidden", { -- delete the empty page once a file replaces it
    group = group,
    callback = function(args)
        if wins.is_empty_page(args.buf) then
            vim.schedule(function()
                pcall(vim.api.nvim_buf_delete, args.buf, {})
            end)
        end
    end,
})

-- scrolling over the tabs switches files; anywhere else scrolls as usual
local last_switch = 0
local function scroll_tabs(key, step)
    return function()
        local pos = vim.fn.getmousepos()
        if not M.mouse_on_tabs(pos) then
            return key
        end
        if vim.uv.now() - last_switch > 150 then -- one swipe sends many scroll events
            last_switch = vim.uv.now()
            vim.schedule(function()
                vim.api.nvim_set_current_win(pos.winid)
                require("ui.tabbar").cycle(step)
            end)
        end
        return ""
    end
end

-- wheel, its normal scroll (left/right swapped by macOS natural scrolling), which way to move through the tabs
for _, map in ipairs({
    { "<ScrollWheelUp>", "<ScrollWheelUp>", -1 },
    { "<ScrollWheelDown>", "<ScrollWheelDown>", 1 },
    { "<ScrollWheelLeft>", "<ScrollWheelRight>", 1 },
    { "<ScrollWheelRight>", "<ScrollWheelLeft>", -1 },
}) do
    vim.keymap.set({ "n", "i", "v" }, map[1], scroll_tabs(map[2], map[3]), { expr = true })
end

return M
