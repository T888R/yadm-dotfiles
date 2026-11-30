return {
	"numToStr/Comment.nvim",
	dependencies = {
		"JoosepAlviste/nvim-ts-context-commentstring",
	},
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		require("ts_context_commentstring").setup({
			enable_autocmd = true,
		})

		-- ts_context_commentstring calls vim.treesitter.get_parser() unguarded,
		-- so its hook raises for buffers with no parser — e.g. `routeros` for
		-- .rsc files (no treesitter grammar exists for RouterOS). Wrapping it in
		-- pcall lets Comment fall back to the buffer's `commentstring` (`# %s`).
		local ts_hook =
			require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook()

		require("Comment").setup({
			pre_hook = function(ctx)
				local ok, commentstring = pcall(ts_hook, ctx)
				commentstring = ok and commentstring or nil
				-- Treesitter has nothing to say for buffers without a grammar
				-- (e.g. `routeros` for .rsc files). Comment's own fallback
				-- (`Comment.ft.calculate`) then crashes on Neovim 0.12, where
				-- `vim.treesitter.get_parser()` returns nil for a parser-less
				-- buffer instead of raising, so short-circuit here and hand it
				-- the buffer's native `commentstring` (`# %s` for RouterOS).
				if not commentstring or commentstring == "" then
					return vim.bo.commentstring ~= "" and vim.bo.commentstring or nil
				end
				return commentstring
			end,
		})
	end,
}
