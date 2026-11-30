-- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/ts_ls.lua
local typescript = require('config.typescript')

return {
    init_options = { hostInfo = 'neovim' },
    cmd = { 'typescript-language-server', '--stdio' },
    filetypes = {
        'javascript',
        'javascriptreact',
        'javascript.jsx',
        'typescript',
        'typescriptreact',
        'typescript.tsx',
    },
    -- Skip Deno files (Supabase edge functions) - they use the Deno global which
    -- ts_ls doesn't recognize. Those files are handled exclusively by denols.
    -- Skip Google Apps Script files - they have no tsconfig/package.json and need
    -- the GAS globals, so they are handled exclusively by ts_gas (lsp/ts_gas.lua).
    -- Not calling on_dir() prevents ts_ls from starting on those buffers.
    root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        if fname:match('supabase/functions/')
            or fname:match('diagnose%-tokens%.ts')
            or fname:match('test_investment_query%.ts')
            or typescript.gas_project_root(fname) then
            return
        end
        local root = vim.fs.root(fname, { 'tsconfig.json', 'jsconfig.json', 'package.json', '.git' })
        if root then
            on_dir(root)
        end
    end,
    handlers = typescript.handlers,
    on_attach = typescript.on_attach,
}
