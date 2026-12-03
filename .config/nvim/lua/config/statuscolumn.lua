-- left of the text, like VS Code: line number, Git bar, then fold arrows that show while the mouse is over this area
local hovered_win -- window whose number area the mouse is over
local diff_ns = vim.api.nvim_create_namespace("gitsigns_signs_") -- where gitsigns.lua puts its Git bars

local function git_bar(buf, lnum) -- 1 cell wide, like vs code's thin bar (sign col is 2)
    local marks = vim.api.nvim_buf_get_extmarks(buf, diff_ns, { lnum - 1, 0 }, { lnum - 1, -1 }, { details = true })
    for _, mark in ipairs(marks) do
        local text = vim.trim(mark[4].sign_text or "")
        if text ~= "" then
            return "%#" .. mark[4].sign_hl_group .. "#" .. text .. "%*"
        end
    end
    return " "
end

local function fold_arrow(lnum, hovered)
    if vim.fn.foldclosed(lnum) == lnum then
        return "\u{eab6}" -- closed folds always show their arrow (Nerd Font chevron right)
    elseif hovered and vim.fn.foldlevel(lnum) > vim.fn.foldlevel(lnum - 1) then
        return "\u{eab4}" -- a fold starts on this line (chevron down)
    end
    return " "
end

function _G.StatusColumn()
    local win = vim.g.statusline_winid
    local buf = vim.api.nvim_win_get_buf(win)
    local in_diff = vim.t[vim.api.nvim_win_get_tabpage(win)].codediff -- both sides get numbers, no Git bar, like VS Code
    if vim.bo[buf].buftype ~= "" and not (in_diff and vim.bo[buf].buftype == "nowrite") then
        return "" -- sidebar, help, terminal...
    end
    local arrow = vim.api.nvim_win_call(win, function()
        return fold_arrow(vim.v.lnum, win == hovered_win)
    end)
    return "%l" .. (in_diff and " " or git_bar(buf, vim.v.lnum)) .. "%#FoldColumn#%@v:lua.FoldArrowClick@" .. arrow .. "%T%* "
end

function _G.FoldArrowClick(_, _, button) -- left-click an arrow to close or open the fold
    if button ~= "l" then
        return
    end
    local pos = vim.fn.getmousepos()
    vim.api.nvim_win_call(pos.winid, function()
        if vim.fn.foldclosed(pos.line) ~= -1 then
            vim.cmd(pos.line .. "foldopen")
        elseif vim.fn.foldlevel(pos.line) > vim.fn.foldlevel(pos.line - 1) then
            vim.cmd(pos.line .. "foldclose")
        end
    end)
end

vim.o.statuscolumn = "%!v:lua.StatusColumn()"
vim.api.nvim_create_autocmd("User", { -- mark diff tabs (codediff.lua)
    pattern = "CodeDiffOpen",
    callback = function(event)
        vim.t[event.data.tabpage].codediff = true
    end,
})
vim.o.mousemoveevent = true -- needed to know where the mouse is
vim.keymap.set({ "n", "i", "v" }, "<MouseMove>", function()
    local pos = vim.fn.getmousepos()
    local info = pos.winid ~= 0 and vim.fn.getwininfo(pos.winid)[1]
    local win = info and pos.wincol <= info.textoff and pos.winid or nil
    if win ~= hovered_win then
        local old = hovered_win
        hovered_win = win
        for _, w in pairs({ old, win }) do -- redraw where the arrows appear or disappear
            if vim.api.nvim_win_is_valid(w) then
                vim.api.nvim__redraw({ win = w, statuscolumn = true })
            end
        end
    end
end)
