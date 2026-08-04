-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Use TypeScript 7's native LSP instead of vtsls. See lua/plugins/tsgo.lua.
vim.g.lazyvim_ts_lsp = "tsgo"

-- nvim-treesitter compiles parsers via `tree-sitter build`, whose Rust `cc`
-- crate defaults to MSVC `cl.exe` on Windows. Without Visual Studio's C++
-- tools that fails with a bare "program not found", so point it at whatever
-- gcc is on PATH. Left alone if CC is already set (e.g. a VS dev shell), and
-- a no-op off Windows, where the CLI finds `cc` by itself.
if vim.fn.has("win32") == 1 and (vim.env.CC == nil or vim.env.CC == "") then
  vim.env.CC = "gcc"
end

if vim.g.neovide then
  vim.g.neovide_refresh_rate = 120
  vim.g.neovide_cursor_animation_length = 0.04
  vim.g.neovide_cursor_trail_size = 0.2
end
