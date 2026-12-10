-- Neovim's settings

-- GENERAL
vim.o.clipboard = "unnamedplus" -- yank and paste use the system clipboard
vim.o.undofile = true -- keep undo history after closing a file
vim.o.swapfile = false
vim.o.updatetime = 250 -- plugins waiting for the cursor to rest (CursorHold) run sooner (default 4000ms)
vim.o.confirm = true -- :q and :bd ask to save instead of failing
vim.o.splitright = true -- new side-by-side splits open on the right
vim.o.splitbelow = true -- new stacked splits open below
vim.o.showtabline = 2 -- tab row from the start, so `nvim .` (oil) doesn't jump when bufferline loads

-- INDENTATION
vim.o.expandtab = true -- spaces, not tabs
vim.o.tabstop = 4
vim.o.shiftwidth = 4

-- SEARCH
vim.o.ignorecase = true -- case-insensitive...
vim.o.smartcase = true -- ...unless the search has a capital letter

-- CURSOR
vim.o.cursorline = true
vim.o.scrolloff = 15 -- lines kept visible above and below the cursor
vim.o.scrolloffpad = 1 -- keep that space at the end of the file too, scrolling past the last line
vim.o.sidescrolloff = 15 -- columns kept visible left and right of the cursor

-- TEXT
vim.o.wrap = false
vim.o.breakindent = true -- if wrap is turned on, wrapped lines keep their indent
vim.o.fillchars = "eob: ,fold: " -- no ~ past the end of a file, no dots after a closed fold
vim.o.selection = "old" -- a selection stops at the line's last character, so deleting doesn't pull up the next line

-- COLUMNS
vim.o.number = true
vim.o.numberwidth = 2 -- narrower number column (default 4)
vim.o.signcolumn = "no" -- statuscolumn.lua draws a thinner Git bar itself

-- FOLDING
vim.o.foldmethod = "indent" -- where Treesitter can't fold by code structure (treesitter.lua)
vim.o.foldlevel = 99 -- open files unfolded
vim.o.foldtext = 'getline(v:foldstart) .. " … "' -- a closed fold shows its first line, then …

-- MOUSE AND POPUPS
vim.o.mouse = "a" -- all modes, including the command line
vim.o.winborder = "rounded" -- floating windows
vim.o.pumborder = "rounded" -- menus, like the right-click menu

-- MARKDOWN
-- Markdown is prose: wrap long lines at word boundaries, keeping list indents
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("markdown_wrap", {}),
    pattern = "markdown",
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true -- break between words, not in the middle of one
        vim.opt_local.breakindent = true -- wrapped lines keep their indent
    end,
})
