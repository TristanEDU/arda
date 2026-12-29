return {
  {
    "omacom/aether.nvim",
    branch = "v3",
    name = "aether",
    priority = 1000,
    opts = {
      transparent = true,
      colors = {
        bg = "#0c191b",
        dark_bg = "#081214",
        darker_bg = "#050d0f",
        lighter_bg = "#182d2e",

        fg = "#e8dfc6",
        dark_fg = "#a6b9a8",
        light_fg = "#f5e9cf",
        bright_fg = "#fff5dd",
        muted = "#a4bda3",

        red = "#ff9976",
        yellow = "#edc478",
        orange = "#f1a565",
        green = "#a3cc85",
        cyan = "#77d2be",
        blue = "#92bce0",
        magenta = "#ceaae3",
        brown = "#dcac8a",

        bright_red = "#ffbca7",
        bright_yellow = "#ffdf95",
        bright_green = "#c6e99f",
        bright_cyan = "#9af3df",
        bright_blue = "#b7dcfa",
        bright_magenta = "#e7c2ef",

        accent = "#edc478",
        cursor = "#fff5dd",
        foreground = "#e8dfc6",
        background = "#0c191b",
        selection = "#365553",
        selection_foreground = "#fff5dd",
        selection_background = "#365553",
      },
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "aether",
    },
  },
}
