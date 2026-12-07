local windows = require("util.windows")

-- closing the last file leaves an empty page, so show the folder list there instead
-- or the dashboard (snacks.lua) when Neovim is open at the root of a Git project
-- runs only after a file closes, so New File's blank page stays
local function replace_empty_page(args)
    if not vim.bo[args.buf].buflisted then
        return -- a plugin's hidden buffer, not a file
    end
    vim.schedule(function()
        local buf = vim.api.nvim_get_current_buf()
        if vim.api.nvim_buf_get_name(buf) ~= "" or not windows.is_empty_page(buf) then
            return
        end
        if vim.uv.fs_stat(vim.fn.getcwd() .. "/.git") then
            Snacks.dashboard.open({ win = vim.api.nvim_get_current_win(), buf = buf }) -- reuses the empty page
            return
        end
        require("oil").open(vim.fn.getcwd(), nil, function()
            -- the empty page is hidden now, delete it so it leaves the buffer line
            if vim.api.nvim_buf_is_valid(buf) and windows.is_empty_page(buf) then
                pcall(vim.api.nvim_buf_delete, buf, {})
            end
        end)
    end)
end

-- the mouse moves the cursor, so hovering and the arrow keys select the same row
-- only while not typing, so a rename in progress keeps its cursor
local function hover_moves_cursor()
    local hovered
    hovered = require("util.mouse").on_hover("oil_hover", function(pos)
        local buf = pos.winid ~= 0 and vim.api.nvim_win_get_buf(pos.winid)
        -- below the list getmousepos still gives the last line, so check that line is where the mouse is
        if
            buf
            and vim.bo[buf].filetype == "oil"
            and pos.line > 0
            and vim.fn.screenpos(pos.winid, pos.line, 1).row == pos.screenrow
        then
            return pos.winid, pos.line
        end
    end, function(win)
        vim.schedule(function()
            local hovered_win, line = hovered()
            local typing = win == vim.api.nvim_get_current_win() and vim.api.nvim_get_mode().mode ~= "n"
            if win == hovered_win and vim.api.nvim_win_is_valid(win) and not typing then
                vim.api.nvim_win_set_cursor(win, { line, 0 })
            end
        end)
    end)
end

return {
    -- folders as lists you edit like text, then :w to apply the changes
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- file icons
    lazy = false, -- handles `nvim some-folder`, oil's README advises against lazy loading
    keys = {
        { "-", "<Cmd>Oil<CR>", desc = "Show this file's folder" },
    },
    opts = {
        delete_to_trash = true,
        win_options = {
            winhighlight = "CursorLine:NeoTreeCursorLine", -- the selected row looks like the sidebar's (catppuccin.lua)
        },
        watch_for_changes = true, -- show new, renamed and deleted files right away, also ones Claude makes
        keymaps = {
            ["<C-s>"] = false, -- keep Ctrl-S for saving, which applies the changes here
            ["<2-LeftMouse>"] = "actions.select", -- double-click opens a file or folder
        },
        view_options = {
            show_hidden = true, -- show dotfiles
            is_always_hidden = function(name)
                return name == ".git"
            end,
        },
    },
    config = function(_, opts)
        require("oil").setup(opts)
        hover_moves_cursor()
        vim.api.nvim_create_autocmd("BufDelete", {
            group = vim.api.nvim_create_augroup("oil_empty_page", {}),
            callback = replace_empty_page,
        })
    end,
}
