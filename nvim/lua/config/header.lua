-- Dashboard header: shows the largest drawing that fits the window.
-- To use another image (needs Pillow and numpy):
--   cd ~/dotfiles/nvim && python3 scripts/img2header.py IMAGE lua/config/NAME.lua
-- then change the name below.
-- If a drawing looks too tall or too wide, regenerate it with another --cell-ratio.
local art = require("config.hachiware")

-- rows taken by padding, buttons, footer, statusline and command line
local OTHER_ROWS = 18

local groups = {}
local function group(fg, bg)
    local name = ("AlphaHeader%d_%d"):format(fg, bg)
    if not groups[name] then
        groups[name] = { fg = art.palette[fg], bg = art.palette[bg] } -- index 0: transparent
        vim.api.nvim_set_hl(0, name, groups[name])
    end
    return name
end

local augroup = vim.api.nvim_create_augroup("AlphaHeader", {})
-- :colorscheme clears custom highlights, so set them again
vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    callback = function()
        for name, hl in pairs(groups) do
            vim.api.nvim_set_hl(0, name, hl)
        end
    end,
})

-- shrinking the window scrolls the dashboard down before a smaller drawing is
-- picked, so go back to the top
vim.api.nvim_create_autocmd("WinResized", {
    group = augroup,
    callback = function()
        vim.schedule(function()
            if vim.bo.filetype == "alpha" then
                vim.fn.winrestview({ topline = 1 })
            end
        end)
    end,
})

local elements = {}
local function element(size)
    if not elements[size] then
        local hl = vim.tbl_map(function(row)
            return vim.tbl_map(function(run)
                return { group(run[1], run[2]), run[3], run[4] }
            end, row)
        end, size.hl)
        elements[size] = { type = "text", val = size.lines, opts = { position = "center", hl = hl } }
    end
    return elements[size]
end

return {
    type = "group",
    -- a function, so alpha picks again when the window is resized
    val = function()
        for _, size in ipairs(art.sizes) do
            if vim.o.lines >= #size.lines + OTHER_ROWS and vim.o.columns >= size.width then
                return { element(size) }
            end
        end
        return { element(art.sizes[#art.sizes]) }
    end,
}
