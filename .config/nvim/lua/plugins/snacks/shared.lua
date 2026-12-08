-- what the dashboard's files share: its size, the version number, and the cells snacks last drew
local M = {}

M.WIDTH = 64 -- room for two columns
M.COLUMN = (M.WIDTH - 4) / 2 -- each column's width, after a 2 space indent and a 2 space gap
local v = vim.version()
M.VERSION = ("v%d.%d.%d"):format(v.major, v.minor, v.patch) -- clicking it or ? opens :help news

-- ACTIONS buttons and RECENT FILES / PROJECTS are drawn as plain text in two columns,
-- so their keys, clicks, hover and arrow keys are handled here, each one a cell on a grid
-- the header and GIT STATUS stay snacks' own items, with snacks' cursor and row highlight
-- each part has its rows, a grid of cell keys and what each key does, rebuilt each time snacks draws
M.menu = { rows = {}, grid = {}, actions = {} }
M.lists = { rows = {}, grid = {}, actions = {} }
M.selected = "n" -- key of the selected cell, nil while the selection is on one of snacks' rows

function M.width(text)
    return vim.fn.strdisplaywidth(text)
end

-- a function, or a command like ":Lazy"
function M.run(action)
    if type(action) == "function" then
        action()
    else
        vim.cmd((action:gsub("^:", "")))
    end
end

return M
