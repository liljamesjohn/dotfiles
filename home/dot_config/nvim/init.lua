-- Neovim config, shared by macOS and Ubuntu. Neovim's defaults cover most things
-- (https://neovim.io/doc/user/vim_diff.html#nvim-defaults); this adds only a few options.
-- No plugins yet. When adding some, use the built-in vim.pack and keep nvim-pack-lock.json
-- in this folder, so every machine gets the same versions (https://neovim.io/doc/user/pack.html).
-- Guard anything Mac-only with vim.fn.has('mac').

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.o.number = true -- line numbers
vim.o.ignorecase = true -- case-insensitive search...
vim.o.smartcase = true -- ...unless the pattern has a capital letter
vim.o.undofile = true -- keep undo history after closing a file
vim.o.scrolloff = 5 -- keep a few lines visible above and below the cursor
vim.o.signcolumn = 'yes' -- no text shifting when signs appear
