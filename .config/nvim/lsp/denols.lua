-- Deno LSP configuration for Supabase edge functions
-- Provides proper autocomplete, type checking, and linting for Deno files
return {
    cmd = { 'deno', 'lsp' },
    filetypes = {
        'javascript',
        'javascriptreact',
        'javascript.jsx',
        'typescript',
        'typescriptreact',
        'typescript.tsx',
    },
    -- Only start denols in actual Deno projects or for the explicitly opted-in
    -- Deno files (e.g. Supabase edge functions). Not calling on_dir() prevents
    -- the client from ever starting, so it can't compete with ts_ls for
    -- definition/rename/etc. on regular TS/JS files.
    root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local is_deno_file = fname:match('supabase/functions/')
            or fname:match('diagnose%-tokens%.ts')
            or fname:match('test_investment_query%.ts')

        local deno_root = vim.fs.root(fname, { 'deno.json', 'deno.jsonc', 'import_map.json' })
        if is_deno_file then
            -- Supabase edge functions run on Deno even without a deno.json.
            on_dir(deno_root or vim.fs.root(fname, { 'supabase', '.git' }) or vim.fs.dirname(fname))
        elseif deno_root then
            on_dir(deno_root)
        end
    end,
    settings = {
        deno = {
            enable = true,
            -- Enable all features for better autocomplete
            lint = true,
            unstable = true,
            codeLens = {
                implementations = true,
                references = true,
                referencesAllFunctions = true,
                test = true,
            },
            suggest = {
                autoImports = true,
                completeFunctionCalls = true,
                names = true,
                paths = true,
                imports = {
                    autoDiscover = true,
                    hosts = {
                        ['https://deno.land'] = true,
                        ['https://esm.sh'] = true,
                        ['https://cdn.skypack.dev'] = true,
                        ['https://unpkg.com'] = true,
                        ['https://jsr.io'] = true,
                    },
                },
            },
            inlayHints = {
                parameterNames = {
                    enabled = 'all',
                    suppressWhenArgumentMatchesName = true,
                },
                parameterTypes = {
                    enabled = true,
                },
                variableTypes = {
                    enabled = true,
                    suppressWhenTypeMatchesName = true,
                },
                propertyDeclarationTypes = {
                    enabled = true,
                },
                functionLikeReturnTypes = {
                    enabled = true,
                },
                enumMemberValues = {
                    enabled = true,
                },
            },
        },
    },
    on_attach = function(client, bufnr)
        -- Enable inlay hints if supported
        if client.server_capabilities.inlayHintProvider then
            vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
        end
    end,
}
