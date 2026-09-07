return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		local ts = require("nvim-treesitter")

		local langs = { "c", "lua", "vim", "javascript", "typescript", "go", "python", "tsx" }

		-- nvim-treesitter (main branch) builds parsers with the `tree-sitter`
		-- CLI, which may not be on PATH yet on first startup. Install it via
		-- mason (idempotent), then poll until it's available, then install the
		-- parsers (no-op if already installed).
		local function ensure_parsers()
			local cli_requested = false
			local attempts = 0
			local function try()
				attempts = attempts + 1
				if vim.fn.executable("tree-sitter") == 1 then
					ts.install(langs)
					return
				end
				if not cli_requested then
					local ok, registry = pcall(require, "mason-registry")
					if ok then
						local pkg_ok, pkg = pcall(registry.get_package, "tree-sitter-cli")
						if pkg_ok and pkg then
							cli_requested = true
							if not pkg:is_installed() and not pkg:is_installing() then
								pcall(pkg.install, pkg)
							end
						end
					end
				end
				if attempts < 120 then
					vim.defer_fn(try, 1000)
				end
			end
			try()
		end
		ensure_parsers()

		-- Highlighting is provided by Neovim core. Start it for any filetype
		-- that has a parser available (e.g. markdown/markdown_inline ship with Nvim).
		vim.api.nvim_create_autocmd("FileType", {
			callback = function(args)
				local ok, parser = pcall(vim.treesitter.get_parser, args.buf)
				if ok and parser then
					vim.treesitter.start(args.buf)
				end
			end,
		})

		-- Experimental tree-sitter indentation (only for installed languages).
		vim.api.nvim_create_autocmd("FileType", {
			pattern = langs,
			callback = function(args)
				local ok, parser = pcall(vim.treesitter.get_parser, args.buf)
				if ok and parser then
					vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})
	end,
}