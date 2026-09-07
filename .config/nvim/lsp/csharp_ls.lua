---@brief
---
--- https://github.com/razzmatazz/csharp-language-server
---
--- Language Server for C#.
---
--- csharp-ls requires the [dotnet-sdk](https://dotnet.microsoft.com/download) to be installed.
---
--- The preferred way to install csharp-ls is with `dotnet tool install --global csharp-ls`.

return {
    cmd = { 'csharp-ls' },
    root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local found = vim.fs.find(function(name)
            return name:match('%.sln$') or name:match('%.slnx$') or name:match('%.csproj$')
        end, { upward = true, path = fname })[1]
        if found then
            on_dir(vim.fs.dirname(found))
        end
    end,
    filetypes = { 'cs' },
    init_options = {
        AutomaticWorkspaceInit = true,
    },
}
