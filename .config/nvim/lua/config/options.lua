-- BEHAVIOR
vim.o.mouse = "a" -- allows mouse in all modes, incl. the command line
vim.o.clipboard = "unnamedplus" -- yank and paste use the system clipboard
vim.o.swapfile = false
vim.o.undofile = true -- keep undo history after closing a file
vim.o.updatetime = 250 -- faster hover and diagnostics (default 4000ms)
vim.o.timeoutlen = 1000 -- ms to wait for the next key of a shortcut
vim.o.winborder = "rounded" -- borders on floating windows and popups
vim.o.pumborder = "rounded" -- and on menus, like the right-click menu

-- CURSOR
vim.o.scrolloff = 15 -- keep # lines visible above and below the cursor
vim.o.sidescrolloff = 15 -- keep # cols visible left and right of cursor
vim.o.cursorline = true -- highlight the cursor's line
-- no ~ past the end of a file; VS Code fold arrows, no other fold marks
vim.o.fillchars = "eob: ,foldopen:,foldclose:,foldsep: ,foldinner: ,fold: "
vim.o.wrap = false -- long lines run off screen and scroll sideways

-- COLUMNS
vim.o.number = true -- line numbers
vim.o.numberwidth = 2 -- min width of number col (default 4)
vim.o.signcolumn = "yes:2" -- always room for 2 icons (errors and Git bars), so text doesn't shift
vim.o.foldcolumn = "1" -- clickable fold arrows

-- FOLDING (za toggles a block, zM/zR close/open all; treesitter.lua folds by code structure)
vim.o.foldmethod = "indent" -- fold by indentation where Treesitter can't
vim.o.foldlevel = 99 -- open files unfolded
vim.o.foldtext = 'getline(v:foldstart) .. " … "' -- folded line ends in … like VS Code

-- INDENTATION
vim.o.tabstop = 4 -- a tab is 4 spaces
vim.o.shiftwidth = 4 -- indent by 4
vim.o.expandtab = true -- insert spaces instead of tabs
vim.o.breakindent = true -- wrapped lines keep their indent

-- SEARCH
vim.o.ignorecase = true -- case-insensitive search...
vim.o.smartcase = true -- ...unless the search has a capital letter
