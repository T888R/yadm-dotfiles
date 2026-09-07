-- Stolen from LazyVim/LazyVim by Folke
local function augroup(name)
	return vim.api.nvim_create_augroup("local_" .. name, { clear = true })
end

-- close some filetypes with <q> - Thanks Folke
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close_with_q"),
	pattern = {
		"PlenaryTestPopup",
		"help",
		"lspinfo",
		"man",
		"notify",
		"qf",
		"spectre_panel",
		"startuptime",
		"tsplayground",
		"checkhealth",
		"fugitive",
		"git",
	},
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true })
	end,
})

-- Highlight on Yank - Thanks Folke
vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup("highlight_yank"),
	callback = function()
		vim.highlight.on_yank()
	end,
})

-- Close QF window on select
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close_on_select"),
	pattern = {
		"qf",
	},
	command = [[nnoremap <buffer> <CR> <CR>:cclose<CR>]],
})

-- Disable ts_context_commentstring autocmd for Oil buffers to prevent nil parser errors
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("disable_context_commentstring_oil"),
	pattern = "oil",
	callback = function()
		-- Clear the context_commentstring autocmds for Oil buffers
		local ok, group = pcall(vim.api.nvim_create_augroup, "context_commentstring_ft", { clear = false })
		if ok then
			local autocmds = vim.api.nvim_get_autocmds({ group = group })
			for _, autocmd in ipairs(autocmds) do
				if autocmd.buffer and autocmd.buffer == vim.api.nvim_get_current_buf() then
					vim.api.nvim_del_autocmd(autocmd.id)
				end
			end
		end
	end,
})
