-- GIT STATUS [branch ↑ahead ↓behind]: the totals, then changed files with their + and - counts, then new files
-- built from git's numbers instead of a terminal box, so the colors and order are ours
-- each file opens its diff (:GitChanges in codediff.lua), d on the title reviews them all
return function()
    local root = require("snacks").git.get_root()
    if not root then
        return nil
    end
    local function git(...)
        return vim.fn.systemlist({ "git", "-C", root, ... })
    end
    local function short(path)
        return #path > 40 and vim.fn.pathshorten(path) or path
    end
    local function open(path, show_diff)
        return function()
            vim.cmd.edit(vim.fn.fnameescape(root .. "/" .. path))
            if show_diff then
                vim.cmd("GitChanges")
            end
        end
    end

    local entries, added, removed = {}, 0, 0 -- each entry is a path, its counts and what opening it does
    local changed = git("diff", "--numstat", "--no-renames", "HEAD")
    for i, line in ipairs(changed) do
        local plus, minus, path = line:match("^(%S+)\t(%S+)\t(.+)$")
        if path then
            added, removed = added + (tonumber(plus) or 0), removed + (tonumber(minus) or 0)
            if i <= 5 then
                local counts = plus == "-" and { { "  binary", hl = "dir" } } -- git gives no counts for images
                    or { { "  +" .. plus, hl = "Added" }, { " -" .. minus, hl = "Removed" } }
                table.insert(entries, { short(path), counts, open(path, true) })
            end
        end
    end
    local new_files = git("ls-files", "--others", "--exclude-standard")
    for i = 1, math.min(3, #new_files) do
        table.insert(entries, { short(new_files[i]), { { "  new", hl = "Added" } }, open(new_files[i], false) })
    end

    -- pad the paths so the counts line up in one column
    local path_width = 0
    for _, entry in ipairs(entries) do
        path_width = math.max(path_width, #entry[1])
    end
    local rows = {}
    for _, entry in ipairs(entries) do
        local path = { entry[1] .. (" "):rep(path_width - #entry[1]), hl = "file" }
        -- desc instead of text, so the row gets a number key on the right like RECENT FILES
        table.insert(rows, { desc = { path, unpack(entry[2]) }, action = entry[3], autokey = true })
    end

    if #rows == 0 then
        table.insert(rows, { text = { { "Nothing to commit", hl = "dir" } } })
    elseif #changed > 0 then -- the totals first and in bold, so they stand out from each file's counts
        table.insert(rows, 1, {
            text = {
                { #changed .. " files changed, ", hl = "DashboardGitTotal" },
                { added .. " insertions(+)", hl = "DashboardGitAdded" },
                { ", ", hl = "DashboardGitTotal" },
                { removed .. " deletions(-)", hl = "DashboardGitRemoved" },
            },
        })
    end

    -- commits not pushed and not pulled yet, only for a branch that tracks a remote
    local branch = git("branch", "--show-current")[1] or ""
    local behind, ahead = (git("rev-list", "--left-right", "--count", "@{upstream}...HEAD")[1] or ""):match(
        "(%d+)%s+(%d+)"
    )
    if ahead and ahead ~= "0" then
        branch = branch .. " ↑" .. ahead
    end
    if behind and behind ~= "0" then
        branch = branch .. " ↓" .. behind
    end

    local section = {
        icon = "\u{e725} ",
        title = "GIT STATUS [" .. branch .. "]",
        key = "d", -- d or clicking the title reviews every change
        action = ":CodeDiff",
        indent = 2, -- rows indent like RECENT FILES
        padding = 1,
    }
    return vim.list_extend(section, rows)
end
