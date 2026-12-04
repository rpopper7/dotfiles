-- a popup in the middle of the screen that asks a question with buttons
-- pick with a click or the button's key, Esc or clicking outside cancels
local M = {}

-- buttons share one color, the default one is a little brighter
local function set_highlights()
    local blend = require("catppuccin.utils.colors").blend
    local function hex(color)
        return string.format("#%06x", color or 0)
    end
    local button_hl = vim.api.nvim_get_hl(0, { name = "PmenuSel", link = false })
    local text_color = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false }).fg or 0xffffff
    local brighter = blend(hex(text_color), hex(button_hl.bg), 0.08)
    vim.api.nvim_set_hl(0, "ConfirmButton", { link = "PmenuSel" })
    vim.api.nvim_set_hl(0, "ConfirmDefault", vim.tbl_extend("force", button_hl, { bg = brighter }))
    vim.api.nvim_set_hl(0, "ConfirmHiddenCursor", { blend = 100, nocombine = true })
end

-- question is a list of { text, highlight } pieces
-- buttons are { label, key, run, default }, stacked in order, Enter picks default
function M.ask(question, buttons)
    set_highlights()
    local text, marks = "  ", {}
    for _, piece in ipairs(question) do
        if piece[2] then
            table.insert(marks, { row = 1, from = #text, to = #text + #piece[1], hl = piece[2] })
        end
        text = text .. piece[1]
    end
    local width = vim.fn.strdisplaywidth(text) + 2

    -- each button is a full width row with its label centered, a blank row after each
    local lines, spans = { "", text, "" }, {}
    local button_width = width - 4
    for _, button in ipairs(buttons) do
        local left_pad = math.floor((button_width - #button.label) / 2)
        local label = string.rep(" ", left_pad)
            .. button.label
            .. string.rep(" ", button_width - left_pad - #button.label)
        table.insert(lines, "  " .. label)
        table.insert(spans, { row = #lines, button = button })
        local hl = button.default and "ConfirmDefault" or "ConfirmButton"
        table.insert(marks, { row = #lines - 1, from = 2, to = 2 + #label, hl = hl })
        table.insert(lines, "")
    end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"
    local ns = vim.api.nvim_create_namespace("confirm")
    for _, mark in ipairs(marks) do
        vim.api.nvim_buf_set_extmark(buf, ns, mark.row, mark.from, { end_col = mark.to, hl_group = mark.hl })
    end

    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = #lines,
        row = math.floor((vim.o.lines - #lines) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        border = "rounded",
        title = { { " \u{ea6c} Warning ", "DiagnosticWarn" } },
        title_pos = "center",
        style = "minimal",
    })
    -- the buttons work in normal mode, and a tab clicked while typing would leave it in insert
    vim.cmd.stopinsert()
    -- hide the cursor while the popup is open, keys and clicks pick the buttons
    local guicursor = vim.o.guicursor
    vim.o.guicursor = "a:ConfirmHiddenCursor"

    local done = false
    local function finish(button)
        if done then
            return
        end
        done = true
        vim.o.guicursor = guicursor
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_close(win, true)
        end
        if button and button.run then
            button.run()
        end
    end

    local function map(lhs, fn)
        vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true })
    end

    for _, button in ipairs(buttons) do
        map(button.key, function()
            finish(button)
        end)
        if button.default then
            map("<CR>", function()
                finish(button)
            end)
        end
    end
    map("<Esc>", function()
        finish()
    end)
    map("q", function()
        finish()
    end)
    map("<LeftRelease>", function()
        local pos = vim.fn.getmousepos()
        if pos.winid ~= win then
            return
        end
        for _, span in ipairs(spans) do
            if pos.line == span.row and pos.column > 2 and pos.column <= 2 + button_width then
                return finish(span.button)
            end
        end
    end)

    -- clicking anywhere else cancels
    vim.api.nvim_create_autocmd("WinLeave", {
        buffer = buf,
        once = true,
        callback = function()
            vim.schedule(finish)
        end,
    })
end

-- Save, Don't Save or Cancel for unsaved files; Save only shows if they all have names to save to
function M.ask_unsaved(bufs, saved, discard)
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufs[1]), ":t")
    local question = #bufs > 1 and { { #bufs .. " files", "Title" }, { " have unsaved changes" } }
        or { { name ~= "" and name or "This file", "Title" }, { " has unsaved changes" } }
    local buttons = {
        { label = "Don't Save", key = "d", run = discard },
        { label = "Cancel", key = "c" },
    }
    local function save()
        for _, buf in ipairs(bufs) do
            local ok, err = pcall(vim.api.nvim_buf_call, buf, vim.cmd.write)
            if not ok then
                return vim.notify(err, vim.log.levels.ERROR)
            end
        end
        saved()
    end
    local all_named = vim.iter(bufs):all(function(buf)
        return vim.api.nvim_buf_get_name(buf) ~= ""
    end)
    if all_named then
        table.insert(buttons, 1, { label = "Save", key = "s", default = true, run = save })
    end
    M.ask(question, buttons)
end

return M
