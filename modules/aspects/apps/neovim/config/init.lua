require("catppuccin-config")
require("flake-root")
require("languages.all")
require("keybinds")
require("blink-cmp-config")
require("treesitter-config")
require("telescope-config")
require("autopairs-config")
require("neotree-config")
require("my-plugins.dotnet-test").setup()
require("copilot-config")
require("luasnip-config")
require("my-plugins.run")
require("gitsigns-config")
require("which-key-config")
require("lualine-config")

vim.opt.expandtab      = true
vim.opt.tabstop        = 4
vim.opt.shiftwidth     = 4
vim.opt.softtabstop    = 4
vim.opt.number         = true
vim.opt.relativenumber = true
vim.opt.laststatus     = 3

vim.diagnostic.config({
    virtual_text = true,
    underline = true,
    signs = true,
    update_in_insert = false,
    float = {
        focusable = false,
        style = "minimal",
        border = "rounded",
        source = true,
        header = "",
        prefix = "",
        close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
    },
})
vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = "*",
    callback = function(args)
        if vim.bo[args.buf].buftype ~= "" then
            return
        end

        local clients = vim.lsp.get_clients({
            bufnr = args.buf,
            method = "textDocument/formatting",
        })
        if #clients == 0 then
            return
        end

        vim.lsp.buf.format({
            bufnr = args.buf,
            async = false,
            timeout_ms = 500,
            filter = function(client)
                return client:supports_method("textDocument/formatting")
            end,
        })
    end,
})
