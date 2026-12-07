-- a Telescope list of projects: recent ones first, then every Git folder in ~/Dev
-- picking one switches to it and restores its session, or searches its files when it has none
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
    for file in Snacks.dashboard.oldfiles() do -- the same guess as the dashboard's PROJECTS
        local root = Snacks.git.get_root(file)
        if root and not vim.tbl_contains(found, root) then
            table.insert(found, root)
        end
    end
    return found
end

local function open_project(dir)
    vim.fn.chdir(dir)
    local persistence = require("persistence")
    if vim.fn.filereadable(persistence.current()) == 1 then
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
            attach_mappings = function(prompt)
                actions.select_default:replace(function()
                    local entry = state.get_selected_entry()
                    actions.close(prompt)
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
