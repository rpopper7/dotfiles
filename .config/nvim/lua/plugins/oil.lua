-- the mouse moves the cursor, so hovering and the arrow keys select the same row
-- only while not typing, so a rename in progress keeps its cursor
local function hover_moves_cursor()
    local hovered
    local mouse = require("util.mouse")
    hovered = mouse.on_hover("oil_hover", function(pos)
        return mouse.row_under(pos, function(win)
            return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "oil"
        end)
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
    end,
}
