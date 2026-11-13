require("amdrel.set")
require("amdrel.remap")
require("amdrel.lazy_init")
require("amdrel.godot")

local augroup = vim.api.nvim_create_augroup
local AmdrelGroup = augroup("Amdrel", {})
local YankGroup = augroup("HighlightYank", {})

local autocmd = vim.api.nvim_create_autocmd

function R(name)
	require("plenary.reload").reload_module(name)
end

vim.filetype.add({
	extension = {
		templ = "templ",
	},
})

vim.filetype.add({
	pattern = {
		[".*%.blade%.php"] = "blade",
	},
})

vim.filetype.add({
	extension = {
		mdx = "markdown",
	},
})

-- For reasons unknown to me, this is somehow not default. At least after
-- updating Neovim to 0.12. Not sure if it's a regression or a bad plugin.
vim.filetype.add({
	extension = {
		html = "html",
	},
})

autocmd("TextYankPost", {
	group = YankGroup,
	pattern = "*",
	callback = function()
		vim.hl.on_yank({
			higroup = "IncSearch",
			timeout = 40,
		})
	end,
})

local function is_noformat(bufnr)
	return vim.fs.root(bufnr, ".noformat") ~= nil
end

autocmd({ "BufWritePre" }, {
	group = AmdrelGroup,
	pattern = "*",
	callback = function(e)
		if not is_noformat(e.buf) then
			vim.cmd([[%s/\s\+$//e]])
		end
	end,
})

autocmd({ "BufReadPost", "BufNewFile" }, {
	group = AmdrelGroup,
	callback = function(e)
		if is_noformat(e.buf) then
			vim.bo[e.buf].fixendofline = false
		end
	end,
})

autocmd({ "BufNewFile", "BufRead" }, {
	group = AmdrelGroup,
	pattern = "*.vue",
	callback = function()
		vim.opt.filetype = "html"
	end,
})

autocmd("LspAttach", {
	group = AmdrelGroup,
	callback = function(e)
		local opts = { buffer = e.buf }
		vim.keymap.set("n", "gd", function()
			vim.lsp.buf.definition()
		end, opts)
		vim.keymap.set("n", "K", function()
			vim.lsp.buf.hover()
		end, opts)
		vim.keymap.set("n", "<leader>vws", function()
			vim.lsp.buf.workspace_symbol()
		end, opts)
		vim.keymap.set("n", "<leader>vd", function()
			vim.diagnostic.open_float()
		end, opts)
		vim.keymap.set("n", "<leader>vca", function()
			vim.lsp.buf.code_action()
		end, opts)
		vim.keymap.set("n", "<leader>vrr", function()
			vim.lsp.buf.references()
		end, opts)
		vim.keymap.set("n", "<leader>vrn", function()
			vim.lsp.buf.rename()
		end, opts)
		vim.keymap.set("n", "[d", function()
			vim.diagnostic.goto_next()
		end, opts)
		vim.keymap.set("n", "]d", function()
			vim.diagnostic.goto_prev()
		end, opts)
	end,
})

autocmd("FileType", {
	pattern = "php",
	callback = function()
		vim.opt_local.autoindent = true
	end,
})

-- Reload unchanged files on focus gain whenever they change in the filesystem.
autocmd({ "CursorHold", "CursorHoldI", "FocusGained" }, {
	command = "if mode() != 'c' | checktime | endif",
	pattern = { "*" },
})

vim.g.netrw_browse_split = 0

vim.api.nvim_create_user_command("FormatDisable", function(args)
	if args.bang then
		-- FormatDisable! will disable formatting just for this buffer
		vim.b.disable_autoformat = true
	else
		vim.g.disable_autoformat = true
	end
end, {
	desc = "Disable autoformat-on-save",
	bang = true,
})

vim.api.nvim_create_user_command("FormatEnable", function()
	vim.b.disable_autoformat = false
	vim.g.disable_autoformat = false
end, {
	desc = "Re-enable autoformat-on-save",
})

-- Helper function for disabling autoformat-on-save for certain projects.
local function disable_autoformat_for(projects)
	local cwd = assert(vim.uv.cwd(), "vim.uv.cwd() is unset")

	for _, project in ipairs(projects) do
		local projects_path = vim.fs.joinpath(vim.fn.expand("~"), "src/" .. project)
		if string.sub(cwd, 1, #projects_path) == projects_path then
			vim.g.disable_autoformat = true
		end
	end
end

-- Disable formatting for any projects that use a lot of formatting that's
-- likely to be clobbered by formatters unintentionally.
--
-- TODO: Investigate if it's possible that I can enable formatting only for new
-- changes not not unchanged lines, depending on the formatter of course.
disable_autoformat_for({ "wikimedia" })
