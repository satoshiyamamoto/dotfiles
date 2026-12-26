return {
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      modes = {
        char = { enabled = false },
      },
    },
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "r", mode = "o", function() require("flash").remote() end, desc = "Remote Flash" },
      { "<c-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Toggle Flash Search" },
    },
  },

  {
    "kylechui/nvim-surround",
    event = "VeryLazy",
  },

  -- HTTP
  {
    "mistweaverco/kulala.nvim",
    ft = { "http", "rest" },
    -- Load before session save/restore hooks run
    event = { "SessionLoadPost", "VimLeavePre" },
    opts = {
      global_keymaps = true,
      global_keymaps_prefix = "<Leader>R",
      -- Pick the env per launch with `KULALA_ENV=stg nvim`; unset or empty keeps kulala's own "default".
      default_env = vim.env.KULALA_ENV,
      -- kulala's own `kulala_http` grammar makes the value in `@var = ...` mandatory and errors on
      -- the empty placeholders these files use; leave highlighting to nvim-treesitter's `http`.
      -- Requests go through kulala-core and don't need it. The LSP is built on it, so it goes too.
      treesitter = { enable = false },
      -- `keymaps = false` is kulala's default, kept explicit.
      lsp = { enable = false, keymaps = false },
      ui = {
        display_mode = "float",
        -- Show the body in the result panel instead of a path to the temp file
        max_response_size = 10 * 1024 * 1024,
      },
    },
  },

  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      current_line_blame = true,
      current_line_blame_opts = {
        delay = 0,
        virt_text_pos = "eol",
      },
      current_line_blame_formatter = " <author>, <author_time:%R> - <summary>",
      on_attach = function(bufnr)
        -- In diff windows keep the diff's own hunk motion: CodeDiff draws its diff without
        -- 'diff', so ask it first; Diffview and :diffthis use Neovim's native motion.
        local function nav(key, dir)
          vim.keymap.set("n", key, function()
            if package.loaded["codediff"] and require("codediff")[dir .. "_hunk"]() then
              return
            end
            if vim.wo.diff then
              vim.cmd.normal({ vim.v.count1 .. key, bang = true })
            else
              require("gitsigns").nav_hunk(dir)
            end
          end, { buffer = bufnr, desc = "Gitsigns " .. dir .. " hunk" })
        end
        nav("]c", "next")
        nav("[c", "prev")
      end,
    },
  },

  {
    "HiPhish/rainbow-delimiters.nvim",
    event = { "BufReadPost", "BufNewFile" },
    main = "rainbow-delimiters.setup",
    opts = {
      strategy = {
        [""] = "rainbow-delimiters.strategy.global",
        vim = "rainbow-delimiters.strategy.local",
      },
      query = {
        [""] = "rainbow-delimiters",
        lua = "rainbow-blocks",
        -- upstream vim query uses the old "dictionnary" node (renamed in the current parser); skip until fixed
        vim = "disabled",
      },
      priority = {
        [""] = 110,
        lua = 210,
      },
      highlight = {
        "RainbowDelimiterRed",
        "RainbowDelimiterYellow",
        "RainbowDelimiterBlue",
        "RainbowDelimiterOrange",
        "RainbowDelimiterGreen",
        "RainbowDelimiterViolet",
        "RainbowDelimiterCyan",
      },
    },
  },

  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
    dependencies = {
      { "nvim-lua/plenary.nvim" },
    },
  },

  {
    "iloginow/vim-stylus",
    event = { "BufReadPost", "BufNewFile" },
  },

  -- Miscellaneous
  {
    "vim-jp/vimdoc-ja",
    keys = {
      { "h", mode = "c" },
    },
    build = "git restore doc/tags-ja",
  },
  {
    "vim-jp/nvimdoc-ja",
    keys = {
      { "h", mode = "c" },
    },
  },
}
