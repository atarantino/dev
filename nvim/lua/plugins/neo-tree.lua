return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = {
    filesystem = {
      -- Match the snacks picker: dotfiles shown, gitignored files still filtered.
      filtered_items = {
        hide_dotfiles = false,
        hide_gitignored = true,
      },
      window = {
        mappings = {
          -- Built-in `toggle_hidden` flips `visible`, which reveals dotfiles and
          -- gitignored files together. Toggle just the dotfiles instead, so `H`
          -- lines up with the picker's <a-h>.
          ["H"] = {
            function(state)
              local items = state.filtered_items
              items.hide_dotfiles = not items.hide_dotfiles
              require("neo-tree.sources.filesystem.commands").refresh(state)
            end,
            desc = "Toggle Dotfiles",
          },
          -- Same idea for gitignored files, mirroring the picker's <a-i>. Kept as
          -- its own filter rather than `visible`, so the two toggles stay independent.
          ["<a-i>"] = {
            function(state)
              local items = state.filtered_items
              items.hide_gitignored = not items.hide_gitignored
              require("neo-tree.sources.filesystem.commands").refresh(state)
            end,
            desc = "Toggle Gitignored",
          },
        },
      },
    },
  },
}
