-- Run from the repository root:
-- nvim --headless -i NONE -n -u nvim/.config/nvim/init.lua -l nvim/tests/markdown_toc.lua
local filename = vim.fn.tempname()
vim.cmd.edit(filename .. ".md")
vim.api.nvim_buf_set_lines(0, 0, -1, false, {
  "# Overview",
  "",
  "## Details ###",
  "",
  "```sh",
  "# A comment",
  "```",
  "",
  "Next section",
  "============",
  "",
  "> Quoted heading",
  "> --------------",
})
local markdown_win = vim.api.nvim_get_current_win()

local function press(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false) end

local function toc_window()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "trouble" then
      return win
    end
  end
end

press("<Space>cs")
local toc_win, lines
assert(
  vim.wait(1000, function()
    toc_win = toc_window()
    if toc_win then
      lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(toc_win), 0, -1, false)
      return table.concat(lines, "\n"):find("Details", 1, true) ~= nil
    end
  end),
  "Markdown <leader>cs should open Trouble"
)

local toc = table.concat(lines, "\n")
assert(toc:find("Overview", 1, true) and toc:find("Next section", 1, true), toc)
assert(not toc:find("A comment", 1, true) and not toc:find("Quoted heading", 1, true), toc)
assert(not toc:find("Details ###", 1, true), toc)

local details_row
for row, line in ipairs(lines) do
  if line:find("Details", 1, true) then
    details_row = row
  end
end
vim.api.nvim_set_current_win(toc_win)
vim.api.nvim_win_set_cursor(toc_win, { assert(details_row), 0 })

local previews = require("trouble.view.preview")
vim.api.nvim_exec_autocmds("CursorMoved", { buffer = vim.api.nvim_get_current_buf() })
assert(vim.wait(1000, previews.is_open), "Moving in the TOC should preview the heading")
local markdown_hl = vim.api.nvim_get_hl_ns({ winid = markdown_win })
assert(markdown_hl == vim.api.nvim_get_namespaces().markdown_normal)
assert(
  vim.api.nvim_get_hl_ns({ winid = previews.preview.win }) == markdown_hl,
  "The preview should use the Markdown window's highlight namespace"
)

press("<CR>")
assert(
  vim.wait(
    1000,
    function()
      return vim.api.nvim_get_current_win() == markdown_win and vim.api.nvim_win_get_cursor(markdown_win)[1] == 3
    end
  ),
  "Enter should jump to the selected heading"
)
press("<Space>cs")
assert(
  vim.wait(1000, function() return not vim.api.nvim_win_is_valid(toc_win) end),
  "Markdown TOC should toggle closed"
)

press("<Space>cs")
assert(vim.wait(1000, function() return toc_window() ~= nil end))
vim.api.nvim_set_current_win(assert(toc_window()))
press("<Space>cs")
assert(vim.wait(1000, function() return toc_window() == nil end), "The TOC should toggle closed from its own pane")

vim.cmd.enew({ bang = true })
vim.cmd.file(filename .. ".txt")
vim.bo.filetype = "markdown"
press("<Space>cs")
assert(require("trouble.api").last_mode == "symbols", "Other extensions should use the LSP symbols mode")
print("PASS: Markdown headings open, jump and toggle in Trouble; other extensions use LSP symbols")
