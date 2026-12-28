-- Let long inline code in PDFs break after a slash or an underscore.
-- Headings are left alone because their text is reused in PDF bookmarks.

local function skip_heading(el)
  return el, false
end

local function breakable_code(el)
  local doc = pandoc.Pandoc({ pandoc.Plain({ el }) })
  local tex = pandoc.write(doc, 'latex'):gsub('%s+$', '')
  tex = tex:gsub('/', '/\\allowbreak{}')
  tex = tex:gsub('\\_', '\\_\\allowbreak{}')
  return pandoc.RawInline('latex', tex)
end

return {
  { traverse = 'topdown', Header = skip_heading, Code = breakable_code },
}
