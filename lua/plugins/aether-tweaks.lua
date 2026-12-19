-- Omarchy themes render through aether.nvim (lua/plugins/theme.lua). Aether paints the
-- cursor line as 20% of the text colour over the background, which glares on themes
-- with near-white text. Tone it down for every theme; opts merge with theme.lua's colors.
return {
  {
    "omacom/aether.nvim",
    name = "aether",
    optional = true,
    opts = {
      on_colors = function(c)
        local blend = require("aether.utils").blend_bg
        c.cursorline_bg = blend(c.fg, 0.07)
      end,
      on_highlights = function(hl, c)
        local blend = require("aether.utils").blend_bg
        -- completion menu selection: accent tint instead of 80% muted grey
        hl.PmenuSel = { bg = blend(c.accent, 0.3), bold = true }
      end,
    },
  },
}
