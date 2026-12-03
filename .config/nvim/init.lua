-- Init.lua

require("config.options")
require("config.keybinds") -- sets the leader key - must load before plugins
require("config.lsp")
require("config.lazy")

require("ui.mouse")
require("ui.filetabs")
require("ui.statuscolumn")
require("ui.previewtab")
require("ui.menu")
