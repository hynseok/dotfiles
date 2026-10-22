vim.cmd("set number")
vim.cmd("set nocursorline")
vim.cmd("set nocursorcolumn")
vim.cmd("set cc=80")
vim.cmd("set mouse=")
vim.cmd([[colorscheme teide-dark]])
-- enabling and setting for nvim-lualine
require('lualine').setup()
vim.opt.undofile = true
-- enable preserve last cursor position
local lastplace = vim.api.nvim_create_augroup("LastPlace", {})
vim.api.nvim_clear_autocmds({ group = lastplace })
vim.api.nvim_create_autocmd("BufReadPost", {
    group = lastplace,
    pattern = { "*" },
    desc = "remember last cursor place",
    callback = function()
        local mark = vim.api.nvim_buf_get_mark(0, '"')
        local lcount = vim.api.nvim_buf_line_count(0)
        if mark[1] > 0 and mark[1] <= lcount then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})
-- reload buffers changed on disk by external tools (e.g. coding agents in other tmux windows)
vim.opt.autoread = true
local autoread = vim.api.nvim_create_augroup("AutoRead", {})
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
    group = autoread,
    desc = "check if file changed on disk",
    callback = function()
        if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then
            vim.cmd("checktime")
        end
    end,
})
vim.api.nvim_create_autocmd("FileChangedShellPost", {
    group = autoread,
    desc = "notify when buffer reloaded",
    callback = function()
        vim.notify("File changed on disk. Buffer reloaded.", vim.log.levels.INFO)
    end,
})
