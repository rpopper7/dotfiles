return {
    -- shows Markdown formatted while editing: colored headings, tables, bullets, hidden ** marks
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown", -- loads only when a Markdown file opens
    dependencies = { "nvim-mini/mini.icons" }, -- heading and code block icons
    opts = {
        heading = {
            width = "block", -- heading bar only as wide as the heading, not the whole window
            left_pad = 1,
            right_pad = 2,
        },
        code = {
            width = "block", -- code blocks only as wide as their longest line
            left_pad = 2,
            right_pad = 4,
            inline = false, -- no gray box behind `inline code`, it keeps its green color
        },
    },
}
