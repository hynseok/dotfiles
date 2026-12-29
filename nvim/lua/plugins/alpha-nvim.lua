return {
        "goolord/alpha-nvim",
        requires = {"kyazdani42/nvim-web-devicons"},
        config = function()
            local alpha = require("alpha")
            local dashboard = require("alpha.themes.dashboard")

            math.randomseed(os.time())

            local function footer()
                local datetime = os.date("🌅 %Y-%m-%d  🕗 %I%p %M:%S")
                local version = vim.version()
                local nvim_version_info = "  ⭐ v" .. version.major .. "." .. version.minor .. "." .. version.patch

                -- alpha aligns both lines to the left edge of the longer one, so center the quote here
                local quote = "なんとかなれーッ!!"
                local info = datetime .. nvim_version_info
                local pad = math.floor((vim.fn.strdisplaywidth(info) - vim.fn.strdisplaywidth(quote)) / 2)
                return string.rep(" ", pad) .. quote .. "\n" .. info
            end

	    -- 'config.alphaheader' is the previous Himmel drawing
	    dashboard.config.layout[2] = require('config.header')

            dashboard.section.buttons.val = {
		dashboard.button("r", "󰈢  Recently opened files", "<Cmd>Telescope oldfiles<CR>"),
      		dashboard.button("f", "  Find file", "<Cmd>Telescope find_files<CR>"),
      		dashboard.button("n", "  New file", "<Cmd>ene<CR>"),
      		dashboard.button("p", "󰂖  Plugins", "<Cmd>Lazy<CR>"),
      		dashboard.button("q", "󰅚  Quit", "<Cmd>qa<CR>"),
            }

            dashboard.section.footer.val = footer()
            dashboard.section.footer.opts.hl = "Constant"

            alpha.setup(dashboard.opts)

            vim.cmd([[ autocmd FileType alpha setlocal nofoldenable ]])
        end
    };
