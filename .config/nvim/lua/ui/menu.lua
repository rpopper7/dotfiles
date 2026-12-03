-- Replacement for Neovim's right click menu
-- Rebuilds on each right-click contextually for where you clicked

local group = vim.api.nvim_create_augroup("menu", {})
vim.cmd("autocmd! nvim.popupmenu")

local function has_lsp()
    return vim.lsp.get_clients({ bufnr = 0 })[1] ~= nil
end

local function on_problem()
    return #vim.diagnostic.get(0, { lnum = vim.fn.line(".") - 1 }) > 0
end

local function on_link()
    return vim.fn.expand("<cfile>"):match("^https?://") ~= nil
end

-- groups of items, with a divider between groups
-- run: what it does in each mode it shows in (n normal, i typing, v selection); show: only when this is true
local file_menu = {
    {
        { "\u{ea9c}", "Go to Definition", run = { ni = "<Cmd>lua vim.lsp.buf.definition()<CR>" }, show = has_lsp },
        { "\u{ea74}", "Show Info", run = { ni = "<Cmd>lua vim.lsp.buf.hover()<CR>" }, show = has_lsp },
        { "\u{eb36}", "Find References", run = { ni = "<Cmd>Telescope lsp_references<CR>" }, show = has_lsp },
        { "\u{ea73}", "Rename Symbol", run = { ni = "<Cmd>lua vim.lsp.buf.rename()<CR>" }, show = has_lsp },
        { "\u{ea6c}", "Show Problem", run = { ni = "<Cmd>lua vim.diagnostic.open_float()<CR>" }, show = on_problem },
        { "\u{ea61}", "Quick Fix", run = { ni = "<Cmd>lua vim.lsp.buf.code_action()<CR>" }, show = on_problem },
        {
            "\u{eb14}",
            "Open Link",
            run = { ni = "<Cmd>lua vim.ui.open(vim.fn.expand('<cfile>'))<CR>" },
            show = on_link,
        },
    },
    {
        { "\u{eb84}", "Format File", run = { ni = "<Cmd>FormatFile<CR>", v = "<Esc><Cmd>FormatFile<CR>" } },
        { "\u{eb85}", "Format Selection", run = { v = ":FormatSelection<CR>" } },
    },
    {
        { "\u{f0190}", "Cut", run = { v = '"+x' } },
        { "\u{ebcc}", "Copy", run = { v = '"+y' } },
        { "\u{eac0}", "Paste", run = { n = '"+gP', i = "<C-r><C-o>+", v = '"+P' } },
        { "\u{f0486}", "Select All", run = { n = "ggVG", i = "<C-Home><C-o>VG", v = "gg0oG$" } },
    },
}

-- neo-tree's own keys
local sidebar_menu = {
    {
        { "\u{ea7f}", "New File", run = { n = "a" } },
        { "\u{ea80}", "New Folder", run = { n = "A" } },
        { "\u{ea73}", "Rename", run = { n = "r" } },
        { "\u{ea81}", "Move to Trash", run = { n = "T" } },
    },
}

local function run_in(item, mode)
    for modes, keys in pairs(item.run) do
        if modes:find(mode, 1, true) then
            return keys
        end
    end
end

local function build(menu, mode, remap)
    vim.cmd("silent! aunmenu PopUp")
    local menu_cmd = mode .. (remap and "menu" or "noremenu")
    local any_shown = false
    for i, items in ipairs(menu) do
        local shown = vim.tbl_filter(function(item)
            return run_in(item, mode) and (not item.show or item.show())
        end, items)
        if #shown > 0 and any_shown then
            vim.cmd(mode .. "noremenu PopUp.-" .. i .. "- <Nop>")
        end
        for _, item in ipairs(shown) do
            local label = item[1] .. "  " .. item[2] -- icon, two spaces, name
            local name = label:gsub("([ .])", "\\%1") -- menu names escape spaces and dots
            local mark = "<Cmd>lua vim.g.menu_chosen = vim.uv.now()<CR>" -- tells click-to-type an item was chosen
            vim.cmd(menu_cmd .. " PopUp." .. name .. " " .. mark .. run_in(item, mode))
            any_shown = true
        end
    end
end

vim.api.nvim_create_autocmd("MenuPopup", {
    group = group,
    callback = function(args)
        require("lualine").refresh({ place = { "statusline" }, force = true }) -- lualine waits for a timer; update it now
        vim.cmd.redrawstatus() -- and draw it before the menu covers the screen
        if vim.bo.filetype == "neo-tree" then
            build(sidebar_menu, args.match, true) -- remap, so the keys run neo-tree's actions
        else
            build(file_menu, args.match, false)
        end
    end,
})
