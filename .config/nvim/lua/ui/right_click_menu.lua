-- the right-click menu, with different items for files, the sidebar and tabs
local windows = require("util.windows")
local M = {}

vim.cmd("autocmd! nvim.popupmenu") -- turn off Neovim's own right-click menu (:h vim_diff)

-- WHEN ITEMS SHOW
local function has_lsp()
    return #vim.lsp.get_clients({ bufnr = 0 }) > 0
end

local function on_problem()
    return #vim.diagnostic.get(0, { lnum = vim.fn.line(".") - 1 }) > 0
end

local function on_link()
    return vim.fn.expand("<cfile>"):match("^https?://") ~= nil
end

local function has_split()
    return #windows.files() > 1
end

-- Replace in File searches the file on disk, so it needs one
local function on_disk()
    return vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 1
end

-- MENUS
-- options for the menu, a divider goes between groups
-- run gives the keys for each mode (n normal, v selection), show controls visibility
local file_menu = {
    {
        { "\u{ea9c}", "Go to Definition", run = { n = "<Cmd>lua vim.lsp.buf.definition()<CR>" }, show = has_lsp },
        { "\u{ea74}", "Show Info", run = { n = "<Cmd>lua vim.lsp.buf.hover()<CR>" }, show = has_lsp },
        { "\u{eb36}", "Find References", run = { n = "<Cmd>Telescope lsp_references<CR>" }, show = has_lsp },
        { "\u{ea73}", "Rename Symbol", run = { n = "<Cmd>lua vim.lsp.buf.rename()<CR>" }, show = has_lsp },
        { "\u{ea6c}", "Show Problem", run = { n = "<Cmd>lua vim.diagnostic.open_float()<CR>" }, show = on_problem },
        { "\u{ea61}", "Quick Fix", run = { n = "<Cmd>lua vim.lsp.buf.code_action()<CR>" }, show = on_problem },
        {
            "\u{eb14}",
            "Open Link",
            run = { n = "<Cmd>lua vim.ui.open(vim.fn.expand('<cfile>'))<CR>" },
            show = on_link,
        },
    },
    {
        { "\u{eb84}", "Format File", run = { n = "<Cmd>FormatFile<CR>", v = "<Esc><Cmd>FormatFile<CR>" } },
        { "\u{eb85}", "Format Selection", run = { v = ":FormatSelection<CR>" } },
    },
    {
        { "\u{f0190}", "Cut", run = { v = '"+x' } },
        { "\u{ebcc}", "Copy", run = { v = '"+y' } },
        { "\u{f014d}", "Paste", run = { n = '"+gP', v = '"+P' } },
        { "\u{f0486}", "Select All", run = { n = "ggVG", v = "gg0oG$" } },
    },
    {
        {
            "\u{eb3d}",
            "Replace in File",
            run = {
                n = "<Cmd>lua require('ui.right_click_menu').replace_in_file()<CR>",
                v = ":<C-u>lua require('ui.right_click_menu').replace_in_file(true)<CR>",
            },
            show = on_disk,
        },
        {
            "\u{eb3c}",
            "Find and Replace",
            run = {
                n = "<Cmd>lua require('grug-far').open({ transient = true })<CR>",
                v = ":<C-u>lua require('grug-far').with_visual_selection({ transient = true })<CR>",
            },
        },
    },
    {
        { "\u{eb56}", "Split Right", run = { n = "<Cmd>vsplit<CR>" } },
        { "\u{eb57}", "Split Down", run = { n = "<Cmd>split<CR>" } },
        { "\u{ea76}", "Close Split", run = { n = "<Cmd>close<CR>" }, show = has_split },
    },
}

-- neo-tree's own keys
local sidebar_menu = {
    remap = true, -- the keys run neo-tree's own actions
    {
        { "\u{ea7f}", "New File", run = { n = "a" } },
        { "\u{ea80}", "New Folder", run = { n = "A" } },
        { "\u{ea73}", "Rename", run = { n = "r" } },
        { "\u{ea81}", "Move to Trash", run = { n = "T" } },
    },
}

-- right clicking a file tab, file_tabs/bar.lua passes how to close the tab clicked
local close_clicked_tab
local tab_menu = {
    name = "]TabMenu", -- ] keeps it off the menu bar
    {
        { "\u{ea76}", "Close", run = { nvi = "<Cmd>lua require('ui.right_click_menu').close_tab()<CR>" } },
    },
}

-- BUILDING A MENU
-- runs before each item so file_mouse.lua knows the click picked an item
local MARK_CHOSEN = "<Cmd>lua require('ui.file_mouse').menu_item_chosen()<CR>"

local function keys_for(item, mode)
    for modes, keys in pairs(item.run) do
        if modes:find(mode, 1, true) then
            return keys
        end
    end
end

local function build(menu, mode)
    local menu_name = menu.name or "PopUp"
    vim.cmd("silent! aunmenu " .. menu_name)
    local menu_cmd = mode .. (menu.remap and "menu" or "noremenu")
    local first_section = true
    for i, section in ipairs(menu) do
        local visible = vim.tbl_filter(function(item)
            return keys_for(item, mode) and (not item.show or item.show())
        end, section)
        if #visible > 0 then
            if not first_section then
                vim.cmd(mode .. "noremenu " .. menu_name .. ".-" .. i .. "- <Nop>")
            end
            first_section = false
        end
        for _, item in ipairs(visible) do
            local icon, text = item[1], item[2]
            local label = (icon .. "  " .. text):gsub("[ .]", "\\%0") -- menu names escape spaces and dots
            vim.cmd(menu_cmd .. " " .. menu_name .. "." .. label .. " " .. MARK_CHOSEN .. keys_for(item, mode))
        end
    end
end

-- AUTOCMDS
vim.api.nvim_create_autocmd("MenuPopup", {
    group = vim.api.nvim_create_augroup("right_click_menu", {}),
    callback = function(args)
        if require("ui.file_tabs.controls").mouse_on_tabs(vim.fn.getmousepos()) then
            vim.cmd("silent! aunmenu PopUp") -- tabs have their own menu, empty one doesn't show
            return
        end
        if windows.is_sidebar() then
            build(sidebar_menu, args.match)
        else
            build(file_menu, args.match)
        end
    end,
})

-- PUBLIC
-- file_tabs/bar.lua calls this on a tab right-click with a function that closes that tab
function M.open_tab_menu(close)
    close_clicked_tab = close
    local mode = vim.fn.mode():sub(1, 1)
    mode = mode:match("[vV\22]") and "v" or mode == "i" and "i" or "n" -- \22 is Ctrl-V, block selection
    build(tab_menu, mode)
    vim.cmd("popup! " .. tab_menu.name) -- ! opens it at the mouse
end

function M.close_tab()
    close_clicked_tab()
end

-- grug-far limited to this file, a \ keeps spaces in the name from splitting it
function M.replace_in_file(visual)
    local opts = { transient = true, prefills = { paths = (vim.fn.expand("%"):gsub(" ", "\\ ")) } }
    if visual then
        require("grug-far").with_visual_selection(opts)
    else
        require("grug-far").open(opts)
    end
end

return M
