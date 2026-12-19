-- avante.nvim needs mega.cmdparse since late 2026 (see its README); LazyVim's ai.avante extra
-- does not list it yet. Drop this file once the extra does.
return {
  {
    "yetone/avante.nvim",
    optional = true,
    dependencies = {
      { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
    },
  },
}
