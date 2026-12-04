-- file tabs sit in each file window's top bar, so the sidebar reaches the top
-- bufferline.lua draws the tabs, this file puts them in place
local wins = require("util.wins")
local M = {}
local group = vim.api.nvim_create_augroup("filetabs", {})

-- the empty page from `nvim some-folder` or closing last file - no tab, no line numbers
function M.is_empty_page(buf)
    local bo = vim.bo[buf]
    local name = vim.api.nvim_buf_get_name(buf)
    return bo.buflisted -- plugins' hidden buffers are unlisted 
        and bo.buftype == ""
        and not bo.modified
        and vim.api.nvim_buf_line_count(buf) == 1
        and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
        and (name == "" or vim.fn.isdirectory(name) == 1) -- the folder from `nvim some-folder` before neotree takes it
end

-- file windows show bufferline's tabs in their top bar, minus the blank it leaves for the sidebar
local TABS = "%{%v:lua.require'ui.filetabs'.tabs()%}"
function M.tabs()
    local draw = rawget(_G, "nvim_bufferline") -- bufferline's draw function, defined once it has loaded
    if not draw then
        return ""
    end
    local tabs, blank = draw(), require("bufferline.offset").get().left
    return vim.startswith(tabs, blank) and tabs:sub(#blank + 1) or tabs
end

-- while a bar is drawn its split counts as the current one so each bar would show its own file as selected
-- instead selected only shows the split you're in, visible to others, other files gray
function M.style_per_split()
    local Buffer = require("bufferline.models").Buffer
    function Buffer:current()
        local in_this_split = vim.g.actual_curwin == nil or tonumber(vim.g.actual_curwin) == vim.api.nvim_get_current_win()
        return in_this_split and self.id == vim.api.nvim_get_current_buf()
    end
    function Buffer:visible()
        return self.id == vim.api.nvim_get_current_buf()
    end
end

local function update(win)
    if wins.is_file(win) then
        vim.wo[win].winbar = TABS
    elseif vim.wo[win].winbar == TABS then -- only take ours away, the sidebar has its own
        vim.wo[win].winbar = ""
    end
end

-- is the mouse over a file window's tabs? sidebar has a top bar too
function M.mouse_on_tabs(pos)
    return rawget(_G, "nvim_bufferline") ~= nil
        and pos.winid ~= 0
        and pos.winrow == 1
        and vim.wo[pos.winid].winbar == TABS
end

vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = function()
        update(vim.api.nvim_get_current_win())
    end,
})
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
        if M.is_empty_page(args.buf) then
            vim.schedule(function()
                pcall(vim.api.nvim_buf_delete, args.buf, {})
            end)
        end
    end,
})

-- scrolling over the tabs switches files; anywhere else scrolls as usual
local last_switch = 0
local function scroll_tabs(key, command)
    return function()
        local pos = vim.fn.getmousepos()
        if not M.mouse_on_tabs(pos) then
            return key
        end
        if vim.uv.now() - last_switch > 150 then -- one swipe sends many scroll events
            last_switch = vim.uv.now()
            vim.schedule(function()
                vim.api.nvim_set_current_win(pos.winid)
                vim.cmd(command)
            end)
        end
        return ""
    end
end

-- wheel, its normal scroll (left/right swapped by macOS natural scrolling, tab command)
for _, map in ipairs({
    { "<ScrollWheelUp>", "<ScrollWheelUp>", "BufferLineCyclePrev" },
    { "<ScrollWheelDown>", "<ScrollWheelDown>", "BufferLineCycleNext" },
    { "<ScrollWheelLeft>", "<ScrollWheelRight>", "BufferLineCycleNext" },
    { "<ScrollWheelRight>", "<ScrollWheelLeft>", "BufferLineCyclePrev" },
}) do
    vim.keymap.set({ "n", "i", "v" }, map[1], scroll_tabs(map[2], map[3]), { expr = true })
end

return M
