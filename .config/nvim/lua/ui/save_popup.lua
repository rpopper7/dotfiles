-- the popup that asks whether to save unsaved files
local M = {}

local PADDING = 2 -- columns between the popup's edge and the text or buttons

-- buttons share one color, the default one is a little brighter
local function set_highlights()
    local blend = require("catppuccin.utils.colors").blend
    local function hex(color)
        return string.format("#%06x", color or 0)
    end
    local button_hl = vim.api.nvim_get_hl(0, { name = "PmenuSel", link = false })
    local text_color = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false }).fg or 0xffffff
    local brighter = blend(hex(text_color), hex(button_hl.bg), 0.08)
    vim.api.nvim_set_hl(0, "SavePopupButton", { link = "PmenuSel" })
    vim.api.nvim_set_hl(0, "SavePopupDefault", vim.tbl_extend("force", button_hl, { bg = brighter }))
    vim.api.nvim_set_hl(0, "SavePopupHiddenCursor", { blend = 100, nocombine = true })
end

-- the question on line 2, then each button as a full width row with its label centered and a blank row after
-- returns the lines, their highlights, and which button is on which line
local function layout(question, buttons)
    local margin = string.rep(" ", PADDING)
    local text, marks = margin, {}
    for _, piece in ipairs(question) do
        if piece[2] then
            table.insert(marks, { line = 2, from = #text, to = #text + #piece[1], hl = piece[2] })
        end
        text = text .. piece[1]
    end

    local lines, button_on_line = { "", text, "" }, {}
    local button_width = vim.fn.strdisplaywidth(text) - PADDING
    for _, button in ipairs(buttons) do
        local left = math.floor((button_width - #button.label) / 2)
        local label = string.rep(" ", left) .. button.label .. string.rep(" ", button_width - left - #button.label)
        table.insert(lines, margin .. label)
        button_on_line[#lines] = button
        local hl = button.default and "SavePopupDefault" or "SavePopupButton"
        table.insert(marks, { line = #lines, from = PADDING, to = PADDING + #label, hl = hl })
        table.insert(lines, "")
    end
    return lines, marks, button_on_line
end

-- a centered popup showing the lines, with the cursor in it
local function open_popup(lines, marks)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"
    local ns = vim.api.nvim_create_namespace("save_popup")
    for _, mark in ipairs(marks) do
        vim.api.nvim_buf_set_extmark(buf, ns, mark.line - 1, mark.from, { end_col = mark.to, hl_group = mark.hl })
    end
    local width = vim.fn.strdisplaywidth(lines[2]) + PADDING
    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = #lines,
        row = math.floor((vim.o.lines - #lines) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        title = { { " \u{ea6c} Warning ", "DiagnosticWarn" } },
        title_pos = "center",
        style = "minimal",
    })
    return buf, win
end

-- question is a list of { text, highlight } pieces, like nvim_echo's
-- buttons are { label, key, run, default }, stacked in order
-- pick one with a click, its key, or Enter for the default, and Esc, q or a click outside cancels
local function ask(question, buttons)
    set_highlights()
    local lines, marks, button_on_line = layout(question, buttons)
    local buf, win = open_popup(lines, marks)
    vim.cmd.stopinsert() -- the keys below are normal mode, and a tab clicked while typing would stay in insert
    local guicursor = vim.o.guicursor
    vim.o.guicursor = "a:SavePopupHiddenCursor" -- keys and clicks pick the buttons, so hide the cursor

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

    local function map(key, fn)
        vim.keymap.set("n", key, fn, { buffer = buf, nowait = true })
    end
    for _, button in ipairs(buttons) do
        local function pick()
            finish(button)
        end
        map(button.key, pick)
        if button.default then
            map("<CR>", pick)
        end
    end
    map("<Esc>", finish)
    map("q", finish)
    map("<LeftRelease>", function()
        local pos = vim.fn.getmousepos()
        local button = pos.winid == win and button_on_line[pos.line]
        if button and pos.column > PADDING and pos.column <= vim.api.nvim_win_get_width(win) - PADDING then
            finish(button)
        end
    end)
    vim.api.nvim_create_autocmd("WinLeave", { -- clicking anywhere else cancels
        buffer = buf,
        once = true,
        callback = function()
            vim.schedule(finish)
        end,
    })
end

-- Save, Don't Save or Cancel for unsaved files, with Save only if they all have names to save to
function M.ask_unsaved(bufs, saved, discard)
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufs[1]), ":t")
    local question = #bufs > 1 and { { #bufs .. " files", "Title" }, { " have unsaved changes" } }
        or { { name ~= "" and name or "This file", "Title" }, { " has unsaved changes" } }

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

    local buttons = {}
    if all_named then
        table.insert(buttons, { label = "Save", key = "s", default = true, run = save })
    end
    table.insert(buttons, { label = "Don't Save", key = "d", run = discard })
    table.insert(buttons, { label = "Cancel", key = "c" })
    ask(question, buttons)
end

return M
