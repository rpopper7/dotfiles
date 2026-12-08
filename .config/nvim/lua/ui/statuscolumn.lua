-- the column left of the text: line number, Git bar and fold arrows
local windows = require("util.windows")
local M = {}

-- the window whose number area the mouse is over, fold arrows shown there
local hovered_win = require("util.mouse").on_hover("statuscolumn", function(pos)
    local wininfo = pos.winid ~= 0 and vim.fn.getwininfo(pos.winid)[1]
    if wininfo and pos.wincol <= wininfo.textoff then
        return pos.winid
    end
end, function(win)
    -- internal (the __) with no public way to redraw one column, :redraw! is the fallback if it breaks
    vim.api.nvim__redraw({ win = win, statuscolumn = true })
end)

-- the blank page from `nvim some-folder`, closing the last file or New File, until you type in it
local function is_empty_page(buf)
    local bo = vim.bo[buf]
    local name = vim.api.nvim_buf_get_name(buf)
    return bo.buflisted -- plugins' hidden buffers are unlisted
        and bo.buftype == ""
        and not bo.modified
        and vim.api.nvim_buf_line_count(buf) == 1
        and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
        and (name == "" or vim.fn.isdirectory(name) == 1) -- the folder from `nvim some-folder` before oil takes it
end

local function git_bar(buf, lnum) -- 1 cell wide
    if not package.loaded.gitsigns then
        return " " -- loads when a file opens
    end
    return (require("gitsigns").statuscolumn(buf, lnum):gsub(" $", "")) -- gitsigns pads to 2 cells, so drop one
end

-- Treesitter marks where a fold starts, which catches a block right after another at the same level
local function fold_starts(lnum)
    if vim.wo.foldmethod == "expr" and vim.wo.foldexpr:find("treesitter") then
        return tostring(vim.treesitter.foldexpr(lnum)):sub(1, 1) == ">"
    end
    return vim.fn.foldlevel(lnum) > vim.fn.foldlevel(lnum - 1) -- indent folds
end

local function fold_arrow(lnum, hovered)
    if vim.fn.foldclosed(lnum) == lnum then
        return "\u{eab6}" -- closed folds always show their arrow (Nerd Font chevron right)
    elseif hovered and fold_starts(lnum) then
        return "\u{eab4}" -- a fold starts on this line (chevron down)
    end
    return " "
end

function M.draw()
    local win = vim.g.statusline_winid
    local buf = vim.api.nvim_win_get_buf(win)
    -- in a diff tab both sides get numbers and no Git bar
    local in_diff = windows.is_diff_tab(vim.api.nvim_win_get_tabpage(win))
    local diff_old_side = in_diff and vim.bo[buf].buftype == "nowrite" -- codediff's old version is a nowrite buffer
    if vim.bo[buf].buftype ~= "" and not diff_old_side then
        return "" -- sidebar, help, terminal...
    end
    if is_empty_page(buf) then
        return "" -- blank until you type in it
    end
    local arrow = " " -- only on the real line, not codediff's old lines drawn above it or wrapped rows
    if vim.v.virtnum == 0 then
        arrow = vim.api.nvim_win_call(win, function()
            return fold_arrow(vim.v.lnum, win == hovered_win())
        end)
    end
    local git_cell = in_diff and " " or git_bar(buf, vim.v.lnum)
    local click = "%@v:lua.require'ui.statuscolumn'.click_fold@"
    local fold_cell = "%#FoldColumn#" .. click .. arrow .. "%T%* " -- then a space before the text
    return "%l" .. git_cell .. fold_cell
end

function M.click_fold(_, _, button) -- left-click an arrow to close or open the fold
    if button ~= "l" then
        return
    end
    local pos = vim.fn.getmousepos()
    vim.api.nvim_win_call(pos.winid, function()
        if vim.fn.foldclosed(pos.line) ~= -1 then
            vim.cmd(pos.line .. "foldopen")
        elseif fold_starts(pos.line) then
            vim.cmd(pos.line .. "foldclose")
        end
    end)
end

vim.o.statuscolumn = "%!v:lua.require'ui.statuscolumn'.draw()"

return M
