-- file tabs, like an editor's: switch between open files, with the newest as an italic preview
require("ui.file_tabs.controls")
require("ui.file_tabs.preview")

return {
    component = require("ui.file_tabs.bar").component, -- what heirline.lua draws
}
