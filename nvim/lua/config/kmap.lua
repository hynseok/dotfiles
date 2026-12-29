-- Toggle Nvim Tree <C-N>
local nvimtree = require("nvim-tree.api")
vim.keymap.set("n", "<C-n>", function() nvimtree.tree.toggle() end)

-- Window Traverse <C-h>, <C-j>, <C-k>, <C-l>
vim.keymap.set("n", "<C-h>", ":wincmd h<CR>", {silent = true})
vim.keymap.set("n", "<C-j>", ":wincmd j<CR>", {silent = true})
vim.keymap.set("n", "<C-k>", ":wincmd k<CR>", {silent = true})
vim.keymap.set("n", "<C-l>", ":wincmd l<CR>", {silent = true})

-- Tab Traverse <tab> <shift><tab>
-- Most terminals send the same key for <tab> and <C-i> (jump forward),
-- so <tab> only switches tabs when there is more than one.
vim.keymap.set("n", "<tab>", function()
	return vim.fn.tabpagenr("$") > 1 and "gt" or "<C-i>"
end, {silent = true, expr = true})
-- For terminals that do tell them apart
vim.keymap.set("n", "<C-i>", "<C-i>")
vim.keymap.set("n", "<S-tab>", "gT", {silent = true})

-- Toggle line number
local line_number_toggle = true
vim.keymap.set("n", "<space>n", function()
	if line_number_toggle then
		vim.cmd('set nonumber')
		line_number_toggle = false
	else
		vim.cmd('set number')
		line_number_toggle = true
	end
end, {silent = true})

-- Toggle cursor highlight
local cursor_highlight_toggle = false
vim.keymap.set("n", "<C-c>", function()
	if cursor_highlight_toggle then
		vim.cmd('set nocursorline')
		vim.cmd('set nocursorcolumn')
		cursor_highlight_toggle = false
	else
		vim.cmd('set cursorline')
		vim.cmd('set cursorcolumn')
		cursor_highlight_toggle = true
	end
end, {silent = true})

-- Telescope 
vim.keymap.set("n", "<space>fw", ":Telescope live_grep<CR>", {silent = true})
vim.keymap.set("n", "<space>ff", ":Telescope find_files<CR>", {silent = true})

-- Alpha dashboard
vim.keymap.set("n", "<space>a", ":Alpha<CR>", {silent = true})

-- LSP keymap on LspAttach
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('my.lsp', {}),
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
    if client:supports_method('textDocument/definition') then
            vim.keymap.set("n", "gd", vim.lsp.buf.definition, {buffer = args.buf})
    end
    --vim.keymap.set('i', '<c-space>', function()
    --    	vim.lsp.completion.get()
    --end)
    --if client:supports_method('textDocument/diagnostic') then
    --        vim.keymap.set("n", "<c-d>n", vim.definition.get_next())
    --        vim.keymap.set("n", "<c-d>p", vim.definition.get_prev())
    --end
  end,
})
