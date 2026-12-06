return {
  {
    "leejh903/codex.nvim",
    lazy = false,
    config = function()
      require("codex").setup()
      require("codex.current_file").setup()
      require("codex").start()
    end,
  },

  {
    -- WebSocket MCP server for /ide integration
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    event = { "VeryLazy" },
    config = true,
    opts = {
      terminal = {
        provider = "none",
      },
      diff_opts = {
        layout = "horizontal", -- "vertical" or "horizontal"
      },
    },
  },
}
