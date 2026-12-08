-- loads Neovim's settings, then the plugins, then this config's own features

require("config.options")
require("config.keymaps") -- sets the leader key, which has to happen before plugins load
require("config.lsp")
require("config.herdr")
require("config.lazy")
require("ui")
