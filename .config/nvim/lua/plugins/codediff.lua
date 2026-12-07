return {
    -- side-by-side Git diff that highlights changed words, opened from the Git tab in neo_tree/init.lua
    "esmuellert/codediff.nvim",
    cmd = "CodeDiff",
    init = function()
        local group = vim.api.nvim_create_augroup("codediff", {})
        -- :GitChanges opens the current file's diff in a new tab that q closes, and ! skips the messages
        vim.api.nvim_create_user_command("GitChanges", function(cmd)
            local function say(msg)
                if not cmd.bang then
                    vim.notify(msg)
                end
            end
            -- resolve: a stowed dotfile like ~/.zshrc links into the repo, but ~ itself isn't one
            local file = vim.fn.resolve(vim.api.nvim_buf_get_name(0))
            if file == "" or vim.bo.buftype ~= "" then
                return say("No file to compare here")
            end
            -- run git in the file's folder, true if it succeeds
            local function git_ok(...)
                return vim.system({ "git", ... }, { cwd = vim.fs.dirname(file) }):wait().code == 0
            end
            local relative_name = "./" .. vim.fs.basename(file)
            if not git_ok("cat-file", "-e", "HEAD:" .. relative_name) then
                return say("New file: no older version to compare")
            elseif git_ok("diff", "--quiet", "HEAD", "--", relative_name) then
                return say("No Git changes in this file")
            end
            -- the diff's new tab: add the sidebar before it's first drawn
            -- codediff opens it after its Git calls, so give up after a moment or a later tab gets it
            local add_sidebar = vim.api.nvim_create_autocmd("TabNewEntered", {
                group = group,
                once = true,
                command = "Neotree show git_status",
            })
            vim.defer_fn(function()
                pcall(vim.api.nvim_del_autocmd, add_sidebar)
            end, 2000)
            vim.cmd("CodeDiff file HEAD")
        end, { bang = true })

        -- the diff always opens in a new tab, and the sidebar belongs to each tab: show it there too, on the Git tab
        vim.api.nvim_create_autocmd("User", {
            group = group,
            pattern = "CodeDiffOpen",
            callback = function(event)
                vim.t[event.data.tabpage].codediff = true -- util/windows.lua is_diff_tab
                if event.data.mode == "standalone" then -- not codediff's own explorer view
                    vim.schedule(function()
                        vim.cmd("Neotree show git_status") -- show doesn't move the cursor out of the diff
                    end)
                end
            end,
        })
    end,
    keys = {
        { "<leader>gd", "<Cmd>GitChanges<CR>", desc = "Diff this file" },
        { "<leader>ga", "<Cmd>CodeDiff<CR>", desc = "Review all changes" }, -- same as d on the dashboard
    },
    opts = {
        highlights = { -- same colors as before (catppuccin.lua)
            line_insert = "DiffAdd",
            line_delete = "DiffDelete",
            char_insert = "GitChangedWordsNew",
            char_delete = "GitChangedWordsOld",
        },
        diff = { layout = "inline" }, -- one pane, old lines shown above the new ones (t toggles side-by-side)
        keymaps = { view = { focus_explorer = false } }, -- keep <leader>e for the sidebar
    },
}
