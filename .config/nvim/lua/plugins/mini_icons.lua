return {
    -- file icons in catppuccin's colors, used by the sidebar, tabs, status bar and oil
    "nvim-mini/mini.icons",
    lazy = true,
    opts = {},
    init = function()
        -- plugins that ask for nvim-web-devicons get mini.icons instead
        package.preload["nvim-web-devicons"] = function()
            require("mini.icons").mock_nvim_web_devicons()
            return package.loaded["nvim-web-devicons"]
        end
    end,
}
