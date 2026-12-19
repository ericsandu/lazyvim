-- Use Hermes (via ACP) as the avante backend instead of an API provider.
return {
  {
    "yetone/avante.nvim",
    optional = true,
    opts = {
      provider = "hermes",
      acp_providers = {
        hermes = { command = "hermes", args = { "acp" }, env = {} },
      },
    },
  },
}
