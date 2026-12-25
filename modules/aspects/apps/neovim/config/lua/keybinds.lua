-- Sets <Space> as a leader
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.keymap.set("n", "gd", vim.lsp.buf.definition, { noremap = true, silent = true, desc = "Go to definition" })
vim.keymap.set("n", "gr", vim.lsp.buf.references, { noremap = true, silent = true, desc = "Go to references" })
vim.keymap.set("n", "K", vim.lsp.buf.hover, { noremap = true, silent = true, desc = "Hover documentation" })
vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { noremap = true, silent = true, desc = "Rename symbol" })
vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { noremap = true, silent = true, desc = "Code action" })
vim.keymap.set("n", "<leader>fm", vim.lsp.buf.format, { noremap = true, silent = true, desc = "Format buffer" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { noremap = true, silent = true, desc = "Diagnostic float" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { noremap = true, silent = true, desc = "Diagnostics to location list" })

vim.keymap.set('n', 'gD', function()
    vim.lsp.buf.definition({
        on_list = function(_options)
            if #_options.items > 0 then
                vim.cmd('vsplit')
                vim.fn.setqflist({}, ' ', _options)
                vim.cmd('cfirst')
            end
        end
    })
end, { desc = 'Go to definition in vertical split' })

-- Telescope
local builtinTelescope = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtinTelescope.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", builtinTelescope.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fb", builtinTelescope.buffers, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fh", builtinTelescope.help_tags, { desc = "Help" })
vim.keymap.set("n", "<leader>fr", builtinTelescope.lsp_references, { desc = "References" })
vim.keymap.set("n", "<leader>fd", builtinTelescope.lsp_definitions, { desc = "Definitions" })
vim.keymap.set("n", "<leader>ft", "<cmd>Telescope<CR>", { desc = "Telescope picker" })
vim.keymap.set("n", "<leader>fs", "<cmd>Telescope luasnip<CR>", {
    desc = "Find snippets",
})

-- Neotree
vim.keymap.set("n", "<leader>o", "<cmd>Neotree<CR>", { noremap = true, silent = true, desc = "Neo-tree" })
vim.keymap.set("n", "<Tab>", "<C-w>w", { noremap = true, silent = true, desc = "Next window" })

-- Dotnet test
vim.keymap.set("n", "<leader>tt", "<cmd>DotnetTestNearest<cr>", { desc = "Test nearest" })
vim.keymap.set("n", "<leader>ta", "<cmd>DotnetTestAll<cr>", { desc = "Test all" })
vim.keymap.set("n", "<leader>tf", "<cmd>DotnetTestFile<cr>", { desc = "Test file" })

-- Run
vim.keymap.set("n", "<leader>rr", "<cmd>Run<cr>", { desc = "Run" })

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
