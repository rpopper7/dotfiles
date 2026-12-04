-- Init.lua

require("config.options")
require("config.keymaps") -- sets the leader key - must load before plugins
require("config.lsp")
require("config.lazy")

require("ui.clicktotype")
require("ui.statuscolumn")
require("ui.previewtab")
require("ui.menu")
require("ui.quit")
