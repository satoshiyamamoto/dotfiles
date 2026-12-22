vim.b.snacks_indent = false

-- 行番号を非表示
vim.opt_local.number = false
vim.opt_local.relativenumber = false

-- Only the window-local text color lives here; the @markup.* colors are global in ui.lua
-- so CodeDiff revision buffers (no filetype, so no ftplugin) get them too.

local ns = vim.api.nvim_create_namespace("markdown_normal")
-- Text: document.color 252
vim.api.nvim_set_hl(ns, "Normal", { fg = "#D0D0D0", bg = "NONE" })
vim.api.nvim_win_set_hl_ns(0, ns)
