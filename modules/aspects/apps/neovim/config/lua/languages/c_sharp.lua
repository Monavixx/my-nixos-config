vim.lsp.config("roslyn", {
    cmd = {
        "Microsoft.CodeAnalysis.LanguageServer", -- or "roslyn-language-server"
        "--logLevel=Information",
        "--extensionLogDirectory=" .. vim.fs.dirname(vim.lsp.log.get_filename()),
        "--stdio",
    },
    capabilities = require("blink.cmp").get_lsp_capabilities(),
})

require("roslyn").setup({
    filewatching = "auto",
})
require("boilersharp").setup({})
