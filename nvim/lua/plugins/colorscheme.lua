return {
  {
    "ribru17/bamboo.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      -- Neovide paints its own window background, so leave bg alone there.
      local transparent = not vim.g.neovide
      require("bamboo").setup({
        -- Bamboo threads this through every group it defines, so it survives a
        -- `:colorscheme` reload -- unlike hand-rolled `nvim_set_hl` overrides.
        transparent = transparent,
        -- ...except Pmenu and Folded, which it leaves opaque. blink.cmp's menu
        -- links to Pmenu, so that one is load-bearing.
        highlights = transparent and {
          Pmenu = { bg = "NONE" },
          Folded = { bg = "NONE" },
        } or {},
      })
      require("bamboo").load()
    end,
  },

  -- Configure LazyVim to use bamboo
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "bamboo",
    },
  },
}
