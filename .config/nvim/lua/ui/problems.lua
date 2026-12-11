-- errors, warnings and hints in a box by the cursor when it rests on their line
-- each problem gets a bold colored title with its icon, then its message in plain text
local M = {}

local severity = vim.diagnostic.severity
local STYLE = { -- icons are the same ones lualine shows in the status bar
    [severity.ERROR] = { icon = "\u{f015a}", label = "Error", color = "DiagnosticError" },
    [severity.WARN] = { icon = "\u{f002a}", label = "Warning", color = "DiagnosticWarn" },
    [severity.INFO] = { icon = "\u{f02fd}", label = "Info", color = "DiagnosticInfo" },
    [severity.HINT] = { icon = "\u{f0336}", label = "Hint", color = "DiagnosticHint" },
}
local ns = vim.api.nvim_create_namespace("problems")

-- bold versions of the problem colors for the titles, made again when the theme changes (light and dark)
local function make_title_colors()
    for _, style in pairs(STYLE) do
        local color = vim.api.nvim_get_hl(0, { name = style.color, link = false })
        vim.api.nvim_set_hl(0, style.color .. "Title", { fg = color.fg, bold = true })
    end
end
make_title_colors()

local PAD = " " -- room between the text and the box's left and right edges

-- the box's lines, and the colors to paint on them as { row, start, end, color }
local function build(problems)
    local lines, paint = {}, {}
    local function add(text, color)
        table.insert(lines, PAD .. text .. PAD)
        if color then
            table.insert(paint, { #lines - 1, #PAD, #PAD + #text, color })
        end
    end
    for i, problem in ipairs(problems) do
        if i > 1 then
            add("") -- a gap between problems
        end
        local style = STYLE[problem.severity]
        local title = style.icon .. " " .. style.label
        local where = vim.trim((problem.source or "") .. " " .. (problem.code or "")) -- like "ts 6387"
        add(where == "" and title or title .. "  " .. where)
        table.insert(paint, { #lines - 1, #PAD, #PAD + #title, style.color .. "Title" })
        if where ~= "" then
            table.insert(paint, { #lines - 1, #PAD + #title + 2, #PAD + #title + 2 + #where, "Comment" })
        end
        for _, line in ipairs(vim.split(problem.message, "\n")) do
            add(line)
        end
        -- extra notes the server attaches, like where something was declared
        for _, info in ipairs(vim.tbl_get(problem, "user_data", "lsp", "relatedInformation") or {}) do
            local file = vim.fs.basename(vim.uri.to_fname(info.location.uri))
            add(("↳ %s (%s:%d)"):format(info.message, file, info.location.range.start.line + 1), "Comment")
        end
    end
    return lines, paint
end

-- opens the box for the cursor's line, if it has problems
function M.show()
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    local problems = vim.diagnostic.get(0, { lnum = row })
    if #problems == 0 then
        return
    end
    table.sort(problems, function(a, b)
        return a.severity < b.severity -- errors first
    end)
    local lines, paint = build(problems)
    local buf, win = vim.lsp.util.open_floating_preview(lines, "", { focus = false, max_width = 80 + 2 * #PAD })
    vim.wo[win].linebreak = true -- long lines wrap between words
    vim.wo[win].breakindent = true -- and wrapped rows keep the padding
    -- wrapping between words can take more rows than Neovim sized the box for
    vim.api.nvim_win_set_config(win, { height = vim.api.nvim_win_text_height(win, {}).all })
    for _, p in ipairs(paint) do
        vim.api.nvim_buf_set_extmark(buf, ns, p[1], p[2], { end_col = p[3], hl_group = p[4] })
    end
    vim.wo[win].winhighlight = "FloatBorder:" .. STYLE[problems[1].severity].color -- the most serious one's color
end

local group = vim.api.nvim_create_augroup("problems", {})
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = make_title_colors })
vim.api.nvim_create_autocmd("CursorHold", {
    group = group,
    callback = function()
        local open = vim.b.lsp_floating_preview -- a box already open, like this one or Show Info's
        if vim.bo.buftype == "" and not (open and vim.api.nvim_win_is_valid(open)) then
            M.show()
        end
    end,
})

return M
