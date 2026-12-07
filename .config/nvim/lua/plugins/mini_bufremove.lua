return {
    -- closes a file but keeps its window open
    "nvim-mini/mini.bufremove",
    keys = {
        {
            "<leader>bd",
            function()
                require("mini.bufremove").delete()
            end,
            desc = "Close file, keep split",
        },
    },
}
