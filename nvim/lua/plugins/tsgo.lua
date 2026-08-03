-- TypeScript 7's native LSP (`tsc --lsp`) as the TS language server, replacing
-- vtsls. Picked in options.lua via `vim.g.lazyvim_ts_lsp = "tsgo"`.
--
-- LazyVim's tsgo extra expects the `tsgo` binary from the pre-GA
-- @typescript/native-preview package, and lspconfig otherwise prefers a
-- project-local binary -- which is still TypeScript 5.x in most repos, and has
-- no --lsp. Pin the command to the global TS 7 install instead, so the server
-- is the same everywhere regardless of what a project pins.
--
-- Drop the cmd override once nvim-lspconfig#4467 lands and tsgo.lua targets
-- `tsc` on its own.
return {
  "neovim/nvim-lspconfig",
  opts = {
    servers = {
      tsgo = {
        cmd = { "tsc", "--lsp", "--stdio" },
        mason = false,
      },
    },
  },
}
