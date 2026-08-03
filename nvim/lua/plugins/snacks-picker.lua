return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        -- Dotfiles are real source in a JS/TS repo: .github/workflows, .eslintrc,
        -- .prettierrc, .claude/. `ignored` stays false, so gitignored files (.env,
        -- node_modules, dist) are still filtered out -- toggle those with <a-i>.
        files = { hidden = true },
        grep = { hidden = true },
      },
    },
  },
}
