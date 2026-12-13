local options = { noremap = true, silent = true }

-- Sets <Space> as a leader
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.keymap.set("n", "gd", vim.lsp.buf.definition, options)
vim.keymap.set("n", "gr", vim.lsp.buf.references, options)
vim.keymap.set("n", "K", vim.lsp.buf.hover, options)
vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, options)
vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, options)
vim.keymap.set("n", "<leader>fm", vim.lsp.buf.format, options)
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, options)
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, options)

vim.keymap.set('n', 'gD', function()
    vim.lsp.buf.declaration({
        on_list = function(_options)
            if #options.items > 0 then
                vim.cmd('vsplit')
                vim.fn.setqflist({}, ' ', _options)
                vim.cmd('cfirst')
            end
        end
    })
end, { desc = 'Go to declaration in vertical split' })

-- Telescope
local builtinTelescope = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtinTelescope.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", builtinTelescope.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fb", builtinTelescope.buffers, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fh", builtinTelescope.help_tags, { desc = "Help" })
vim.keymap.set("n", "<leader>fr", builtinTelescope.lsp_references, { desc = "References" })
vim.keymap.set("n", "<leader>fd", builtinTelescope.lsp_definitions, { desc = "Definitions" })
vim.keymap.set("n", "<leader>ft", "<cmd>Telescope<CR>")
vim.keymap.set("n", "<leader>fs", "<cmd>Telescope luasnip<CR>", {
    desc = "Find snippets",
})

-- Neotree
vim.keymap.set("n", "<Tab>", "<C-w>w", options)

-- Dotnet test
vim.keymap.set("n", "<leader>tt", "<cmd>DotnetTestNearest<cr>")
vim.keymap.set("n", "<leader>ta", "<cmd>DotnetTestAll<cr>")
vim.keymap.set("n", "<leader>tf", "<cmd>DotnetTestFile<cr>")

-- Run
vim.keymap.set("n", "<leader>rr", "<cmd>Run<cr>")

-- insert mode keybinds
vim.keymap.set("i", "<Esc>", function()
    local suggestion = require("copilot.suggestion")
    if suggestion.is_visible() then
        suggestion.dismiss()
    else
        -- Fallback to standard escape behavior
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", true)
    end
end, { desc = "Dismiss Copilot suggestion or exit insert mode" })

-- copilot keybinds
local copilotSuggestion = require("copilot.suggestion")
vim.keymap.set("i", "<C-g>", copilotSuggestion.next)
vim.keymap.set("i", "<C-y>", copilotSuggestion.accept)
