return {
    -- auto-close and auto-rename HTML/JSX tags: <div> adds </div>
    "windwp/nvim-ts-autotag",
    event = { "BufReadPre", "BufNewFile" }, -- Pre, not Post: it hooks in when the file type is set (its README)
    opts = {},
}
