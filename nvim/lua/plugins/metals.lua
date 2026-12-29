return {
  "scalameta/nvim-metals",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  ft = { "scala", "sbt", "java" },
  opts = function()
    local metals_config = require("metals").bare_config()

    -- Metals needs JDK 17+, but the system default java is 8 (kept as is).
    -- The JDK comes from: cs java-home --jvm temurin:17
    local jdks = vim.fn.glob(
      vim.env.HOME
        .. "/.cache/coursier/arc/https/github.com/adoptium/temurin17-binaries/releases/download/*/*/*/bin/java",
      true,
      true
    )
    if #jdks > 0 then
      metals_config.cmd_env = { JAVA_HOME = vim.fs.dirname(vim.fs.dirname(jdks[#jdks])) }
    else
      vim.notify("Metals: JDK 17 not found. Run: cs java-home --jvm temurin:17", vim.log.levels.WARN)
    end

    metals_config.on_attach = function(client, bufnr)
    end

    return metals_config
  end,
  config = function(self, metals_config)
    local nvim_metals_group = vim.api.nvim_create_augroup("nvim-metals", { clear = true })
    
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "scala", "sbt", "java" },
      callback = function()
        require("metals").initialize_or_attach(metals_config)
      end,
      group = nvim_metals_group,
    })
  end,
}
