-- closes a file the safe way, asking first if it has unsaved changes
local function close(buf)
    require("mini.bufremove").delete(buf)
end

return {
    -- open files (buffers) along the top of the screen, with tab pages on the right
    "akinsho/bufferline.nvim",
    version = "*",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    event = { "BufReadPre", "BufNewFile" }, -- when a file opens, so the dashboard doesn't jump
    keys = { -- Space b also has Close file (mini_bufremove.lua)
        { "<leader>bo", "<Cmd>BufferLineCloseOthers<CR>", desc = "Close other files" }, -- asks about unsaved ones
        { "<leader>bp", "<Cmd>BufferLinePick<CR>", desc = "Pick a file by letter" },
    },
    opts = {
        options = {
            close_command = close, -- the default closes without asking to save
            right_mouse_command = close,
            offsets = { -- tabs start right of the sidebar, under the project's folder name
                {
                    filetype = "neo-tree",
                    text = function()
                        return vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
                    end,
                    separator = true,
                },
            },
        },
    },
}
