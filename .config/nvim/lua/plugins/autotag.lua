return {
    -- auto-close and auto-rename HTML/JSX tags: <div> adds </div>
    "windwp/nvim-ts-autotag",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
}
