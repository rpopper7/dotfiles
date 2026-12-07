-- the right-click menu, with different items for files, the sidebar and folder lists
local windows = require("util.windows")
local M = {}

vim.cmd("autocmd! nvim.popupmenu") -- turn off Neovim's own right-click menu (:h vim_diff)
vim.keymap.set("i", "<RightMouse>", "<Esc><RightMouse>", { desc = "Right-click leaves typing first" })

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
    -- looking at the code under the cursor
    {
        { "\u{ea9c}", "Go to Definition", run = { n = "<Cmd>lua vim.lsp.buf.definition()<CR>" }, show = has_lsp },
        { "\u{eb36}", "Find All Uses", run = { n = "<Cmd>Telescope lsp_references<CR>" }, show = has_lsp },
        { "\u{ea74}", "Show Info", run = { n = "<Cmd>lua vim.lsp.buf.hover()<CR>" }, show = has_lsp },
        { "\u{ea6c}", "Show Problem", run = { n = "<Cmd>lua vim.diagnostic.open_float()<CR>" }, show = on_problem },
        {
            "\u{eb14}",
            "Open Link",
            run = { n = "<Cmd>lua vim.ui.open(vim.fn.expand('<cfile>'))<CR>" },
            show = on_link,
        },
    },
    -- changing the code
    {
        { "\u{ea61}", "Quick Fix", run = { n = "<Cmd>lua vim.lsp.buf.code_action()<CR>" }, show = on_problem },
        { "\u{eb84}", "Format File", run = { n = "<Cmd>FormatFile<CR>", v = "<Esc><Cmd>FormatFile<CR>" } },
        { "\u{eb85}", "Format Selection", run = { v = ":FormatSelection<CR>" } },
        { "\u{ea73}", "Rename Symbol", run = { n = "<Cmd>lua vim.lsp.buf.rename()<CR>" }, show = has_lsp },
    },
    {
        {
            "\u{eb3d}",
            "Replace in this File",
            run = {
                n = "<Cmd>lua require('ui.right_click_menu').replace_in_file()<CR>",
                v = ":<C-u>lua require('ui.right_click_menu').replace_in_file(true)<CR>",
            },
            show = on_disk,
        },
        {
            "\u{eb3c}",
            "Replace in All Files",
            run = {
                n = "<Cmd>lua require('grug-far').open({ transient = true })<CR>",
                v = ":<C-u>lua require('grug-far').with_visual_selection({ transient = true })<CR>",
            },
        },
    },
    {
        { "\u{f0190}", "Cut", run = { v = '"+x' } },
        { "\u{ebcc}", "Copy", run = { v = '"+y' } },
        { "\u{f014d}", "Paste", run = { n = '"+gP', v = '"+P' } },
        { "\u{f0486}", "Select All", run = { n = "ggVG", v = "gg0oG$" } },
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

-- oil's folder list is edited like text, so changes wait until Apply
local function has_changes()
    return vim.bo.modified
end
local folder_menu = {
    remap = true, -- - runs oil's own action
    {
        { "\u{ea7f}", "New File or Folder", run = { n = "o" } }, -- a name ending in / makes a folder
        { "\u{ea81}", "Delete", run = { n = "dd" } }, -- goes to the Trash once applied
        { "\u{eaa1}", "Parent Folder", run = { n = "-" } },
    },
    {
        { "\u{eb4b}", "Apply Changes", run = { n = "<Cmd>write<CR>" }, show = has_changes },
        {
            "\u{eae2}",
            "Discard Changes",
            run = { n = "<Cmd>lua require('oil').discard_all_changes()<CR>" },
            show = has_changes,
        },
    },
}

-- BUILDING A MENU
local function keys_for(item, mode)
    for modes, keys in pairs(item.run) do
        if modes:find(mode, 1, true) then
            return keys
        end
    end
end

local function build(menu, mode)
    local menu_name = "PopUp"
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
            vim.cmd(menu_cmd .. " " .. menu_name .. "." .. label .. " " .. keys_for(item, mode))
        end
    end
end

-- AUTOCMDS
vim.api.nvim_create_autocmd("MenuPopup", {
    group = vim.api.nvim_create_augroup("right_click_menu", {}),
    callback = function(args)
        if windows.is_sidebar() then
            build(sidebar_menu, args.match)
        elseif vim.bo.filetype == "oil" then
            build(folder_menu, args.match)
        else
            build(file_menu, args.match)
        end
    end,
})

-- PUBLIC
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
