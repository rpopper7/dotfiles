-- hides the text cursor in lists where a highlighted row already shows where you are
local M = {}

local HIDDEN = "n-v-sm:HiddenCursor" -- see-through (catppuccin.lua), : commands still show it

function M.hide(hidden)
    if hidden then
        vim.opt.guicursor:append(HIDDEN)
    else
        vim.opt.guicursor:remove(HIDDEN)
    end
end

return M
