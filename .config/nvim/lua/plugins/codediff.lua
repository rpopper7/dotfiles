return {
    -- VS Code's diff view (its own diff algorithm), opened from the Git tab in neotree.lua
    "esmuellert/codediff.nvim",
    cmd = "CodeDiff",
    init = function()
        -- :GitChanges opens the current file's diff in a new tab (q closes); ! skips the messages
        vim.api.nvim_create_user_command("GitChanges", function(cmd)
            local say = function(msg)
                if not cmd.bang then
                    vim.notify(msg)
                end
            end
            local file = vim.api.nvim_buf_get_name(0)
            if file == "" or vim.bo.buftype ~= "" then
                return say("No file to compare here")
            end
            local git = function(...) -- run git in the file's folder, true if it succeeds
                return vim.system({ "git", ... }, { cwd = vim.fs.dirname(file) }):wait().code == 0
            end
            local name = "./" .. vim.fs.basename(file)
            if not git("cat-file", "-e", "HEAD:" .. name) then
                return say("New file: no older version to compare")
            elseif git("diff", "--quiet", "HEAD", "--", name) then
                return say("No Git changes in this file")
            end
            vim.cmd("CodeDiff file HEAD")
        end, { bang = true })
        vim.cmd([[nnoremenu PopUp.Show\ Git\ Changes <Cmd>GitChanges<CR>]])
    end,
    keys = {
        { "<leader>gd", "<Cmd>GitChanges<CR>", desc = "Show Git changes" },
    },
    opts = {
        highlights = { -- same colors as before (catppuccin.lua)
            line_insert = "DiffAdd",
            line_delete = "DiffDelete",
            char_insert = "GitChangedWordsNew",
            char_delete = "GitChangedWordsOld",
        },
        keymaps = { view = { focus_explorer = false } }, -- keep <leader>e for the sidebar
    },
}
