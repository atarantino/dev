-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- <leader>uv -- swap the truncated end-of-line diagnostic for the full message
-- rendered below the cursor's line. Long messages clip at the window edge;
-- <leader>cd (float) always wraps.
local virtual_text -- LazyVim's icon-prefixed config, stashed so we can restore it
Snacks.toggle({
  name = "Virtual Lines",
  get = function()
    return vim.diagnostic.config().virtual_lines ~= false
  end,
  set = function(s)
    if s then
      virtual_text = vim.diagnostic.config().virtual_text
    end
    vim.diagnostic.config({
      virtual_lines = s and { current_line = true } or false,
      virtual_text = not s and (virtual_text or true) or false,
    })
  end,
}):map("<leader>uv")
