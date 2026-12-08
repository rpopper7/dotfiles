-- inside a Herdr pane, right-click opens Neovim's menu, the pane border still opens Herdr's

if vim.env.HERDR_PANE_ID and vim.fn.executable("herdr") == 1 then
    -- "pane" sends right-clicks to Neovim, "herdr" gives them back to Herdr
    local function right_click_to(target)
        return vim.system({ "herdr", "pane", "input", "--current", "--right-click", target })
    end

    right_click_to("pane")
    vim.api.nvim_create_autocmd("VimLeavePre", {
        group = vim.api.nvim_create_augroup("herdr_right_click", {}),
        callback = function()
            right_click_to("herdr"):wait(500) -- wait so it finishes before Neovim quits
        end,
    })
end
