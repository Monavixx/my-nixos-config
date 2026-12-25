local wk = require("which-key")

wk.setup({
    preset = "classic",
    delay = 300,
})

wk.add({
    { "<leader>c", group = "Code" },
    { "<leader>f", group = "Find" },
    { "<leader>h", group = "Git hunks" },
    { "<leader>r", group = "Run / Rename" },
    { "<leader>t", group = "Test" },
})
