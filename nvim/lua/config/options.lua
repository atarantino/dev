-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Use TypeScript 7's native LSP instead of vtsls. See lua/plugins/tsgo.lua.
vim.g.lazyvim_ts_lsp = "tsgo"

if vim.g.neovide then
  vim.g.neovide_refresh_rate = 120
  vim.g.neovide_cursor_animation_length = 0.04
  vim.g.neovide_cursor_trail_size = 0.2
end
