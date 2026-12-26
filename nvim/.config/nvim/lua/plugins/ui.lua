local ui_status = { msg_showcmd = "", msg_showmode = "" }

local function refresh_lualine_status()
  if package.loaded.lualine then
    require("lualine").refresh({ place = { "statusline" }, force = true })
    vim.api.nvim__redraw({ statusline = true, flush = true })
  end
end

return {
  -- Snacks
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    init = function()
      -- Rex and Herdr support Kitty placeholders but are not recognized by Snacks.
      if vim.env.TERM_PROGRAM == "rex" or vim.env.TERM_PROGRAM == "herdr" then
        vim.env.SNACKS_GHOSTTY = vim.env.SNACKS_GHOSTTY or "true"
      end

      -- :Hunk [targets...] -> `hunk diff --watch`; while its float is alive, reload that session instead.
      local term
      vim.api.nvim_create_user_command("Hunk", function(c)
        local root = Snacks.git.get_root()
        if term and term.buf and vim.api.nvim_buf_is_valid(term.buf) then
          local cmd = vim.list_extend({ "hunk", "session", "reload", "--repo", root, "--", "diff" }, c.fargs)
          vim.system(cmd, { text = true }, function(out)
            if out.code ~= 0 then
              vim.schedule(function() Snacks.notify.error(out.stderr, { title = "hunk" }) end)
            end
          end)
          term:show()
        else
          term = Snacks.terminal(
            vim.list_extend({ "hunk", "diff", "--watch" }, c.fargs),
            { cwd = root, win = { style = "lazygit" } }
          )
        end
      end, {
        nargs = "*",
        desc = "hunk diff in a float",
        complete = function(lead)
          local refs = vim.fn.systemlist({
            "git",
            "for-each-ref",
            "--format=%(refname:short)",
            "refs/heads",
            "refs/remotes",
            "refs/tags",
          })
          vim.list_extend(refs, { "--staged", "HEAD" })
          return vim.tbl_filter(function(r) return vim.startswith(r, lead) end, refs)
        end,
      })
    end,
    opts = {
      dashboard = {},
      image = {},
      indent = {},
      notifier = {},
      picker = {},
      statuscolumn = {},
    },
    keys = {
      -- Top Pickers & Explorer
      { "<leader><space>", function() Snacks.picker.smart() end, desc = "Smart Find Files" },
      { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
      { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete buffer (keep layout)" },
      { "<leader>/", function() Snacks.picker.grep() end, desc = "Grep" },
      { "<leader>:", function() Snacks.picker.command_history() end, desc = "Command History" },
      { "<leader>n", function() Snacks.picker.notifications() end, desc = "Notification History" },
      -- Productivity Tools
      { "<Leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
      { "<Leader>gd", "<Cmd>Hunk origin/main<CR>", desc = "Hunk diff vs origin/main" },
      { "<Leader>gD", ":Hunk ", desc = "Hunk diff (type ref)" },
      { "<c-/>", function() Snacks.terminal() end, desc = "Toggle Terminal", mode = { "n", "t" } },
      { "<c-_>", function() Snacks.terminal() end, desc = "Toggle Terminal", mode = { "n", "t" } },
    },
  },

  {
    "nvim-mini/mini.icons",
    lazy = true,
    opts = {},
    init = function()
      package.preload["nvim-web-devicons"] = function()
        require("mini.icons").mock_nvim_web_devicons()
        return package.loaded["nvim-web-devicons"]
      end
    end,
  },

  -- Notifications / UI enhancements
  {
    "folke/trouble.nvim",
    event = { "VeryLazy" },
    keys = {
      { "<Leader>xx", "<Cmd>Trouble diagnostics toggle<CR>", desc = "Diagnostics (Trouble)" },
      { "<Leader>xX", "<Cmd>Trouble diagnostics toggle filter.buf=0<CR>", desc = "Buffer Diagnostics (Trouble)" },
      {
        "<Leader>cs",
        function()
          local markdown = require("trouble.sources.markdown")
          require("trouble").toggle(markdown.matches(vim.api.nvim_get_current_buf()) and "markdown_toc" or "symbols")
        end,
        desc = "Symbols / Markdown TOC (Trouble)",
      },
      {
        "<Leader>cl",
        "<Cmd>Trouble lsp toggle focus=false win.position=right<CR>",
        desc = "LSP Definitions / references / ... (Trouble)",
      },
      { "<Leader>xL", "<Cmd>Trouble loclist toggle<CR>", desc = "Location List (Trouble)" },
      { "<Leader>xQ", "<Cmd>Trouble qflist toggle<CR>", desc = "Quickfix List (Trouble)" },
    },
    opts = {
      modes = {
        lsp = { win = { position = "right" } },
      },
    },
    config = function(_, opts)
      require("trouble").setup(opts)

      local signs = {
        Error = " ",
        Warn = " ",
        Hint = " ",
        Info = " ",
      }
      vim.diagnostic.config({
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = signs.Error,
            [vim.diagnostic.severity.WARN] = signs.Warn,
            [vim.diagnostic.severity.HINT] = signs.Hint,
            [vim.diagnostic.severity.INFO] = signs.Info,
          },
        },
      })
    end,
  },

  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "VeryLazy",
    priority = 1000,
    config = function()
      require("tiny-inline-diagnostic").setup()
      vim.diagnostic.config({ virtual_text = false }) -- Disable Neovim's default virtual text diagnostics
    end,
  },

  {
    "kevinhwang91/nvim-bqf",
    ft = "qf",
    dependencies = {
      { "junegunn/fzf" },
    },
  },

  {
    "stevearc/quicker.nvim",
    ft = "qf",
    keys = {
      { "<Leader>q", function() require("quicker").toggle() end, desc = "Toggle Quickfix" },
      { "<Leader>Q", function() require("quicker").toggle({ loclist = true }) end, desc = "Toggle Loclist" },
    },
    opts = {},
  },

  {
    "stevearc/oil.nvim",
    lazy = false, -- Load at startup so oil, not the builtin dir plugin, takes over `nvim .`.
    keys = {
      { "-", "<Cmd>Oil<CR>", desc = "Open parent directory (Oil)" },
    },
    opts = {},
  },

  {
    "folke/which-key.nvim",
    event = { "VeryLazy" },
    opts = {
      win = { row = -1 }, -- Keep the global statusline visible with cmdheight=0.
      spec = {
        { "<leader>o", group = "overseer" },
        { "<leader>R", group = "kulala" },
        -- Multiple cursors (:help multicursor). Keep descriptions short: which-key sizes its
        -- columns by the longest row, so a long one collapses the g/z menus into one column.
        { "Q", desc = "Toggles a multicursor", mode = "n" },
        { "Q", desc = "Places a cursor on each line", mode = "x" },
        { "zq", desc = "Places a cursor at {motion}", mode = { "n", "x" } },
        { "q=", desc = "Toggles 'follow' mode", mode = "n" },
        { "gQ", desc = "Restores the previous multicursors", mode = "n" },
        { "g<C-a>", desc = "Inserts an ascending number", mode = "n" },
        { "]C", desc = "Jump to the [count]'th next cursor", mode = "n" },
        { "[C", desc = "Jump to the [count]'th previous cursor", mode = "n" },
        { "<C-l>", desc = "Clears multicursors", mode = "n" },
      },
    },
    keys = {
      {
        "<leader>?",
        function() require("which-key").show({ global = false }) end,
        desc = "Buffer Local Keymaps (which-key)",
      },
    },
  },

  -- Themes
  {
    "folke/tokyonight.nvim",
    lazy = false,
    enabled = true,
    priority = 1000,
    config = function()
      require("tokyonight").setup({
        style = "night",
        transparent = true,
        styles = {
          -- Style to be applied to different syntax groups
          -- Value is any valid attr-list value for `:help nvim_set_hl`
          comments = { italic = true },
          keywords = { italic = true },
          functions = {},
          variables = {},
          -- Background styles. Can be "dark", "transparent" or "normal"
          sidebars = "transparent", -- style for sidebars, see below
          floats = "transparent", -- style for floating windows
        },
        on_highlights = function(hl, colors)
          hl.LspHover = { fg = colors.fg_float, bg = colors.bg }
          hl.LspHoverBorder = { fg = colors.border_highlight, bg = colors.bg }
          hl.BlinkCmpMenu.bg = colors.bg
          hl.BlinkCmpDoc.bg = colors.bg
          hl.VertSplit = { fg = "#000000" }
          hl.WinSeparator = { fg = "#000000" }
          hl["@property.json"] = { fg = "#7aa2f7" }
          hl["@property.yaml"] = { fg = "#f7768e" }
          hl["@property.gotmpl"] = { fg = "#f7768e" }
          hl.CursorLineNr = { fg = "#737AA2" }
          -- Markdown colors matching the Glow (glamour dark.json) theme:
          -- https://github.com/charmbracelet/glamour/blob/master/styles/dark.json
          -- Global rather than a window namespace: CodeDiff revision buffers have no filetype, so the
          -- markdown ftplugin never runs there. Set here so tokyonight re-applies them on :colorscheme.
          hl["@markup.heading.markdown"] = { link = "Normal" } -- fallback for table header cells
          hl["@markup.heading.1.markdown"] = { fg = "#FFFF87", bg = "#5F5FFF", bold = true }
          for level = 2, 5 do
            hl["@markup.heading." .. level .. ".markdown"] = { fg = "#00AFFF", bold = true }
          end
          hl["@markup.heading.6.markdown"] = { fg = "#00AF5F" }
          hl["@markup.list.markdown"] = { link = "Normal" }
          hl["@markup.raw.block.markdown"] = { fg = "#C4C4C4" }
          hl["@markup.raw.markdown_inline"] = { fg = "#FF5F5F", bg = "#303030" }
          hl.markdownLink = { fg = "#00AF5F", bold = true }
          hl.markdownUrl = { fg = "#008787", underline = true }
          hl["@markup.link.label"] = { link = "markdownLink" }
          hl["@markup.link.url"] = { link = "markdownUrl" }
          -- render-markdown.nvim overlays (it is lazy-loaded, and tokyonight resets its groups on :colorscheme)
          hl.RenderMarkdownBullet = { link = "Normal" }
          -- Code: code.color 203/236
          -- nocombine keeps these non-empty: a bare bg = "NONE" counts as unset, so render-markdown's
          -- default=true link (a visible bg) would win when it loads.
          hl.RenderMarkdownCode = { bg = "NONE", nocombine = true }
          hl.RenderMarkdownCodeBorder = { bg = "NONE", nocombine = true }
          hl.RenderMarkdownCodeInline = { link = "@markup.raw.markdown_inline" }
          -- Table border: terminal foreground (Ghostty TokyoNight foreground)
          hl.RenderMarkdownTableHead = { fg = "#C0CAF5" }
          hl.RenderMarkdownTableRow = { fg = "#C0CAF5" }
          hl.RenderMarkdownLink = { link = "markdownUrl" }
          -- Other: hr.color 240
          hl.RenderMarkdownDash = { fg = "#585858" }
        end,
      })
      vim.cmd("colorscheme tokyonight")
    end,
  },

  {
    "nvim-lualine/lualine.nvim",
    event = { "VeryLazy" },
    init = function()
      vim.api.nvim_create_autocmd("UIEnter", {
        once = true,
        callback = function()
          -- Mirror status text without taking over ui2's message rendering.
          vim.ui_attach(vim.api.nvim_create_namespace("dotfiles.lualine_status"), {
            ext_messages = true,
            set_cmdheight = false,
          }, function(event, content)
            if ui_status[event] == nil then
              return
            end
            ui_status[event] =
              table.concat(vim.tbl_map(function(chunk) return chunk[2] end, content)):gsub("%%", "%%%%")
            if vim.in_fast_event() then
              vim.schedule(refresh_lualine_status)
            else
              refresh_lualine_status()
            end
          end)
        end,
      })
    end,
    opts = function()
      return {
        options = {
          theme = "auto",
          component_separators = { left = "", right = "" },
          section_separators = { left = "", right = "" },
          globalstatus = true,
        },
        sections = {
          lualine_x = {
            { function() return ui_status.msg_showcmd end, color = { fg = "#ff9e64" } },
            { function() return ui_status.msg_showmode end, color = { fg = "#ff9e64" } },
            {
              "searchcount",
              color = { fg = "#ff9e64" },
            },
            {
              function() return vim.bo.filetype == "http" and vim.g.kulala_selected_env or "" end,
              icon = { "", color = { fg = "#428890" } },
            },
            "encoding",
            "fileformat",
            "filetype",
          },
          lualine_z = {
            "location",
            {
              "datetime",
              style = "%-I:%M %p",
            },
          },
        },
        inactive_sections = {
          lualine_x = { "location" },
        },
      }
    end,
    dependencies = {
      { "folke/tokyonight.nvim" },
    },
  },

  { "Bekaboo/dropbar.nvim", event = { "BufReadPost", "BufNewFile" }, opts = {} },

  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = { "BufReadPost", "BufNewFile" },
    keys = function()
      local keys = {
        { "<leader>bo", "<cmd>BufferLineCloseOthers<cr>", desc = "Close other buffers" },
        { "<leader>bp", "<cmd>BufferLinePick<cr>", desc = "Pick buffer" },
        { "<leader>0", "<cmd>BufferLineGoToBuffer -1<cr>", desc = "Go to last buffer" },
      }
      for i = 1, 9 do
        table.insert(
          keys,
          { "<leader>" .. i, "<cmd>BufferLineGoToBuffer " .. i .. "<cr>", desc = "Go to buffer " .. i }
        )
      end
      return keys
    end,
    opts = {
      options = {
        numbers = function(opts) return opts.raise(opts.ordinal) end,
        offsets = {
          {
            filetype = "snacks_layout_box",
            text = "󰙅  File Explorer",
            separator = true,
          },
        },
      },
    },
    config = true,
  },

  { "sindrets/diffview.nvim", cmd = { "DiffviewOpen", "DiffviewFileHistory" }, opts = {} },

  { "esmuellert/codediff.nvim", cmd = "CodeDiff", opts = {} },
}
