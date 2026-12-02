return {
    -- Git changes in one view: margin bars, inline deleted lines on demand
    "nvim-mini/mini.diff",
    event = { "BufReadPost", "BufNewFile" }, -- load when a file opens
    init = function()
        -- :GitChanges shows/hides the inline diff, also in the right-click menu
        vim.api.nvim_create_user_command("GitChanges", function()
            local diff = require("mini.diff")
            if diff.get_buf_data(0) then -- nil in empty or non-file buffers
                diff.toggle_overlay(0)
            else
                vim.notify("No Git changes to show here")
            end
        end, {})
        vim.cmd([[nnoremenu PopUp.Show/Hide\ Git\ Changes <Cmd>GitChanges<CR>]])
    end,
    keys = {
        { "<leader>gd", "<Cmd>GitChanges<CR>", desc = "Show/hide Git changes inline" },
    },
    opts = {
        view = { style = "sign", signs = { add = "▎", change = "▎", delete = "▸" } }, -- VS Code-style margin bars
    },
}
