-- Init.lua

require("config.options")
require("config.keymaps") -- sets the leader key - must load before plugins
require("config.lsp")
require("config.lazy")

require("ui.file_tabs")
require("ui.file_mouse")
require("ui.statuscolumn")
require("ui.right_click_menu")
