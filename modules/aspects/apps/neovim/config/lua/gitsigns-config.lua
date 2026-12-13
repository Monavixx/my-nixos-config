local gs = require("gitsigns")

vim.keymap.set("n", "]c", function() gs.nav_hunk("next") end)
vim.keymap.set("n", "[c", function() gs.nav_hunk("prev") end)
vim.keymap.set("n", "<leader>hs", gs.stage_hunk)
vim.keymap.set("n", "<leader>hr", gs.reset_hunk)
vim.keymap.set("n", "<leader>hp", gs.preview_hunk)
