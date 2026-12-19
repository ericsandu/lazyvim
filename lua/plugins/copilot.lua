-- Copilot stays installed (LazyVim ai.copilot extra) but never attaches by default.
-- Toggle for the current session with <leader>uC or `:lua vim.g.copilot_enabled = true`.
vim.g.copilot_enabled = false

return {
  {
    "zbirenbaum/copilot.lua",
    opts = {
      should_attach = function(bufnr)
        return vim.g.copilot_enabled and vim.bo[bufnr].buflisted and vim.bo[bufnr].buftype == ""
      end,
    },
    keys = {
      {
        "<leader>uC",
        function()
          vim.g.copilot_enabled = not vim.g.copilot_enabled
          vim.cmd(vim.g.copilot_enabled and "Copilot attach" or "Copilot detach")
          vim.notify("Copilot " .. (vim.g.copilot_enabled and "enabled" or "disabled"))
        end,
        desc = "Toggle Copilot",
      },
    },
  },
}
