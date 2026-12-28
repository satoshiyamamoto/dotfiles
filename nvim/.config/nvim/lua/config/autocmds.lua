vim.lsp.handlers["window/showMessage"] = function(_, result, ctx)
  local client = vim.lsp.get_client_by_id(ctx.client_id)
  local highlight = ({ "ErrorMsg", "WarningMsg" })[result.type] or "Normal"
  vim.api.nvim_echo(
    { { ("LSP[%s] %s"):format(client and client.name or ctx.client_id, result.message), highlight } },
    true,
    {
      kind = "lsp_message",
    }
  )
end

vim.api.nvim_create_autocmd("LspProgress", {
  callback = function(ev)
    local value = ev.data.params.value
    if type(value) ~= "table" or not value.kind then
      return
    end

    local done = value.kind == "end"
    local message = vim.trim(value.message or "")
    if not done and message == "" then
      message = vim.trim(value.title or "")
    end
    local silent = message == "" or message:lower():gsub("^100%%%s*", ""):match("^done[.!]?$") ~= nil
    if silent and not done then
      return
    end

    -- An empty completion clears native progress without drawing a message.
    vim.api.nvim_echo(silent and {} or { { message } }, false, {
      id = ("lsp.%d.%s"):format(ev.data.client_id, ev.data.params.token),
      kind = "progress",
      source = "vim.lsp",
      title = not silent and value.title or nil,
      status = done and "success" or "running",
      percent = not silent and (done and 100 or value.percentage) or nil,
    })
  end,
})

-- When the snacks terminal is shown, starship's $fill makes the first prompt
-- line exactly the terminal width, so the cursor is rendered one row too high
-- (on the status line) due to libvterm pending-wrap. Re-send the PTY winsize to
-- make the shell redraw its ZLE and resync the cursor.
vim.api.nvim_create_autocmd("BufWinEnter", {
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "snacks_terminal" then
      return
    end
    local job = vim.b[ev.buf].terminal_job_id
    if job then
      vim.fn.jobresize(job, vim.api.nvim_win_get_width(0), vim.api.nvim_win_get_height(0))
    end
  end,
})

-- Native replacements for nvim-colorizer.lua and nvim-ts-autotag.
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then
      return
    end
    if client:supports_method("textDocument/documentColor", ev.buf) then
      vim.lsp.document_color.enable(true, { bufnr = ev.buf })
    end
    if client:supports_method("textDocument/linkedEditingRange", ev.buf) then
      vim.lsp.linked_editing_range.enable(true, { client_id = client.id })
    end
  end,
})
