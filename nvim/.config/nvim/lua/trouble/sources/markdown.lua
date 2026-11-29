local Item = require("trouble.item")

local M = {
  config = {
    modes = {
      markdown_toc = {
        desc = "Markdown table of contents",
        title = "{hl:Title}Markdown TOC{hl} {count}",
        source = "markdown",
        events = { "BufEnter", { event = "TextChanged", main = true } },
        sort = { "pos" },
        format = "{text} {pos}",
        win = { position = "right" },
        keys = { ["<leader>cs"] = "close" },
        auto_close = true,
      },
    },
  },
}

function M.matches(buf) return vim.filetype.match({ filename = vim.api.nvim_buf_get_name(buf) }) == "markdown" end

function M.preview(_, preview)
  -- The floating preview covers the Markdown window but has its own highlights.
  local parent = vim.api.nvim_win_get_config(preview.win).win
  if parent and vim.api.nvim_win_get_buf(parent) == preview.buf then
    vim.api.nvim_win_set_hl_ns(preview.win, vim.api.nvim_get_hl_ns({ winid = parent }))
  end
end

function M.get(cb, ctx)
  local buf = ctx.main.buf
  if not M.matches(buf) then
    return cb({})
  end
  local ok, parser = pcall(vim.treesitter.get_parser, buf, "markdown")
  if not ok or not parser then
    return cb({})
  end

  local query = vim.treesitter.query.parse(
    "markdown",
    [[
      ([(atx_heading) (setext_heading)] @heading
        (#not-has-ancestor? @heading block_quote list_item))
    ]]
  )
  local items, parents = {}, {}
  for _, heading in query:iter_captures(parser:parse()[1]:root(), buf) do
    local atx = heading:type() == "atx_heading"
    local marker = heading:named_child(atx and 0 or 1)
    local level = tonumber(marker:type():match("_h(%d)_"))
    local title = vim.treesitter.get_node_text(heading:field("heading_content")[1] or marker, buf)
    if atx then
      title = title:gsub("[ \t]+#+[ \t]*$", "")
    end
    local row, col = heading:start()

    while parents[#parents] and parents[#parents].level >= level do
      table.remove(parents)
    end
    local item = Item.new({
      source = "markdown",
      buf = buf,
      pos = { row + 1, col },
      text = vim.trim(title:gsub("%s*\n%s*", " ")),
      level = level,
      parent = parents[#parents],
    })
    items[#items + 1] = item
    parents[#parents + 1] = item
  end
  Item.add_id(items)
  cb(items)
end

return M
