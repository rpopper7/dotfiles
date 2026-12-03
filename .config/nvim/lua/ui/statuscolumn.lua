-- left of the text: line number, Git bar, then fold arrows that show while the mouse is over this area
local group = vim.api.nvim_create_augroup("statuscolumn", {})
local hovered_win -- window whose number area the mouse is over

local function git_bar(buf, lnum) -- 1 cell wide
    if not package.loaded.gitsigns then
        return " " -- loads when a file opens
    end
    return (require("gitsigns").statuscolumn(buf, lnum):gsub(" $", "")) -- gitsigns pads to 2 cells, so drop one
end

-- does a fold start on this line? Treesitter marks starts with ">": comparing fold levels misses a block that
-- comes right after another one (an `if` after a `for`), since both lines have the same level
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

function _G.StatusColumn()
    local win = vim.g.statusline_winid
    local buf = vim.api.nvim_win_get_buf(win)
    local in_diff = vim.t[vim.api.nvim_win_get_tabpage(win)].codediff -- diff tabs: both sides get numbers, no Git bar
    if vim.bo[buf].buftype ~= "" and not (in_diff and vim.bo[buf].buftype == "nowrite") then
        return "" -- sidebar, help, terminal...
    end
    if require("ui.filetabs").is_empty_page(buf) then
        return "" -- blank until you type in it
    end
    local arrow = vim.api.nvim_win_call(win, function()
        return fold_arrow(vim.v.lnum, win == hovered_win)
    end)
    local git = in_diff and " " or git_bar(buf, vim.v.lnum)
    local fold = "%#FoldColumn#%@v:lua.FoldArrowClick@" .. arrow .. "%T%* " -- clickable, then a space before the text
    return "%l" .. git .. fold
end

function _G.FoldArrowClick(_, _, button) -- left-click an arrow to close or open the fold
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

vim.o.statuscolumn = "%!v:lua.StatusColumn()"

vim.api.nvim_create_autocmd("User", { -- mark diff tabs (codediff.lua)
    group = group,
    pattern = "CodeDiffOpen",
    callback = function(event)
        vim.t[event.data.tabpage].codediff = true
    end,
})

local function redraw(win) -- where the arrows appear or disappear
    if win and vim.api.nvim_win_is_valid(win) then
        vim.api.nvim__redraw({ win = win, statuscolumn = true })
    end
end

vim.o.mousemoveevent = true -- needed to know where the mouse is

-- watch mouse moves instead of mapping <MouseMove>: a mapping takes the move away from the right-click menu,
-- which then closes as soon as the mouse moves
local mouse_move = vim.keycode("<MouseMove>")
vim.on_key(function(key)
    if key ~= mouse_move then
        return
    end
    local pos = vim.fn.getmousepos()
    local info = pos.winid ~= 0 and vim.fn.getwininfo(pos.winid)[1]
    local win = info and pos.wincol <= info.textoff and pos.winid or nil
    if win ~= hovered_win then
        local old = hovered_win
        hovered_win = win
        redraw(old)
        redraw(win)
    end
end, vim.api.nvim_create_namespace("statuscolumn")) -- named, so reloading replaces instead of adding
