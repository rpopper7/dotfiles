-- a Telescope list of projects: recent ones first, then every Git folder in ~/Dev
-- picking one saves and closes the current project, then restores the new one's session or searches its files
local snacks = require("snacks")
local M = {}

local DEV = vim.fn.expand("~/Dev")

-- Git folders up to 3 levels down, like ~/Dev/Python/comic-formatter, skipping node_modules and hidden folders
local function dev_projects()
    local found = {}
    local function should_look_inside(name)
        return name ~= "node_modules" and not name:match("^%.")
    end
    for path, kind in vim.fs.dir(DEV, { depth = 3, skip = should_look_inside }) do
        local dir = DEV .. "/" .. path
        if kind == "directory" and vim.uv.fs_stat(dir .. "/.git") then
            table.insert(found, dir)
        end
    end
    table.sort(found)
    return found
end

local function recent_projects()
    local found = {}
    for file in snacks.dashboard.oldfiles() do -- the same guess as the dashboard's PROJECTS
        local root = snacks.git.get_root(file)
        if root and not vim.tbl_contains(found, root) then
            table.insert(found, root)
        end
    end
    return found
end

-- saves this project's session and closes its files, so the next project starts clean
-- false when a file has unsaved changes
local function leave_project()
    local persistence = require("persistence")
    local files = vim.tbl_filter(function(buf)
        return vim.bo[buf].buflisted and vim.bo[buf].buftype == ""
    end, vim.api.nvim_list_bufs())
    for _, buf in ipairs(files) do
        if vim.bo[buf].modified then
            local name = vim.fn.bufname(buf)
            local msg = ("Save or close %s before switching projects"):format(name ~= "" and name or "the new file")
            vim.notify(msg, vim.log.levels.WARN)
            return false
        end
    end
    local has_named_file = vim.iter(files):any(function(buf)
        return vim.api.nvim_buf_get_name(buf) ~= ""
    end)
    if persistence.active() and has_named_file then
        persistence.fire("SavePre") -- closes the sidebar first (persistence.lua)
        persistence.save()
        persistence.fire("SavePost")
    end
    local bufremove = require("mini.bufremove")
    for _, buf in ipairs(files) do
        bufremove.delete(buf) -- keeps the windows, the session or file search fills them
    end
    return true
end

local function open_project(dir)
    if not leave_project() then
        return
    end
    local persistence = require("persistence")
    vim.fn.chdir(dir)
    -- same lookup as persistence.load: this branch's session, then the project's main one
    local has_session = vim.fn.filereadable(persistence.current()) == 1
        or vim.fn.filereadable(persistence.current({ branch = false })) == 1
    if has_session then
        persistence.load()
    else
        require("telescope.builtin").find_files()
    end
end

function M.pick()
    local projects = recent_projects()
    for _, dir in ipairs(dev_projects()) do
        if not vim.tbl_contains(projects, dir) then
            table.insert(projects, dir)
        end
    end
    local actions, state = require("telescope.actions"), require("telescope.actions.state")
    require("telescope.pickers")
        .new({}, {
            prompt_title = "Projects",
            finder = require("telescope.finders").new_table({
                results = projects,
                entry_maker = function(dir)
                    local shown = vim.fn.fnamemodify(dir, ":~")
                    return { value = dir, display = shown, ordinal = shown }
                end,
            }),
            sorter = require("telescope.config").values.generic_sorter({}),
            attach_mappings = function(prompt_bufnr)
                actions.select_default:replace(function()
                    local entry = state.get_selected_entry()
                    actions.close(prompt_bufnr)
                    if entry then
                        open_project(entry.value)
                    end
                end)
                return true
            end,
        })
        :find()
end

return M
