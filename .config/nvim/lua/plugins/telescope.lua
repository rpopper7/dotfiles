-- the mouse moves the selection, so hovering and the arrow keys select the same row
local function hover_moves_selection()
    local mouse = require("util.mouse")
    local hovered
    hovered = mouse.on_hover("telescope_hover", function(pos)
        return mouse.row_under(pos, function(win)
            return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "TelescopeResults"
        end)
    end, function(win)
        vim.schedule(function()
            local hovered_win, line = hovered()
            -- the search box has focus while you type, and its picker owns the results list
            local picker = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf())
            if win == hovered_win and picker and picker.results_win == win then
                picker:set_selection(line - 1)
            end
        end)
    end)
end

-- opens the result under the mouse when the click lets go
-- the press and the release both stay in Telescope, so the release can't turn into a selection in the opened file
local function open_clicked(prompt_bufnr)
    local picker = require("telescope.actions.state").get_current_picker(prompt_bufnr)
    local pos = vim.fn.getmousepos()
    if picker and pos.winid == picker.results_win then
        picker:set_selection(pos.line - 1)
        require("telescope.actions").select_default(prompt_bufnr)
    end
end

return {
    -- search popup: files, text in files, open files, help
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope", -- also load when :Telescope is typed
    keys = {
        { "<leader>ff", "<Cmd>Telescope find_files<CR>", desc = "Search files by name" },
        { "<leader>fg", "<Cmd>Telescope live_grep<CR>", desc = "Search text in all files" },
        { "<leader>fb", "<Cmd>Telescope buffers<CR>", desc = "Search open files" },
        { "<leader>fo", "<Cmd>Telescope oldfiles<CR>", desc = "Search recent files" },
        {
            "<leader>fp",
            function()
                require("util.projects").pick()
            end,
            desc = "Search projects", -- recent ones and everything in ~/Dev (util/projects.lua)
        },
        { "<leader>fh", "<Cmd>Telescope help_tags<CR>", desc = "Search Neovim help" },
    },
    opts = function()
        -- pressing selects a result (Telescope's own), letting go opens it like in the sidebar
        local click = { ["<LeftRelease>"] = open_clicked, ["<2-LeftMouse>"] = false }
        return { defaults = { mappings = { i = click, n = click } } }
    end,
    config = function(_, opts)
        require("telescope").setup(opts)
        hover_moves_selection()
    end,
}
