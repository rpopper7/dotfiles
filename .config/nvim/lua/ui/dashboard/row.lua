-- a line of dashboard text built piece by piece, remembering where each cell starts and ends
local width = require("ui.dashboard.shared").width

local Row = {}
Row.__index = Row

function Row.new()
    return setmetatable({ chunks = {}, bytes = 0, cols = 0, cells = {} }, Row)
end

function Row:add(text, hl)
    table.insert(self.chunks, { text, hl = hl })
    self.bytes, self.cols = self.bytes + #text, self.cols + width(text)
    return self
end

-- paint is how the cell looks when selected: "edge" and "sides" for button borders, "fill" for list rows
function Row:cell(key, paint, build)
    local from, cols = self.bytes, self.cols
    build(self)
    if key then
        table.insert(
            self.cells,
            { key = key, paint = paint, from = from, to = self.bytes, left = cols + 1, right = self.cols }
        )
    end
    return self
end

function Row:pad_to(cols)
    return self:add((" "):rep(math.max(cols - self.cols, 0)))
end

-- the row as a snacks item, keeping its plain text to find it on screen later
function Row:item()
    self.text = table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
    end, self.chunks))
    return { text = self.chunks }
end

return Row
