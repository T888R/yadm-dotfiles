return {
	"mason-org/mason.nvim",
	opts = {
		-- Make the mason-installed binaries available to the built-in LSP client
		-- (vim.lsp.config) which resolves `cmd` via $PATH.
		PATH = "prepend",
	},
}
