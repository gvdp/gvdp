-- Turns site/resume.md into a grotesk-cv document (pdf/resume.typ), so the
-- markdown stays the single source of truth for both the website and the PDF.
--
-- Recognised patterns (see site/resume.md):
--   * "# Name", then "**Title** · 📍 _Location_", then a line of contact links.
--   * "## Section" headings; sections listed in RIGHT_PANE go in the narrow
--     right column, the rest in the wide left column.
--   * "### Company" followed by one or more role paragraphs:
--       **Role**  \n _dates_ · 📍 _location_
--   * Education: "**Degree** – Institution (year)".
--   * "**Label**: value" lists: language entries in "Languages", skill tags in
--     "Technical Skills", plain bullets elsewhere.
--   * Raw HTML paragraphs (the <sub> footer) and horizontal rules are dropped.

local RIGHT_PANE = { ['Technical Skills'] = true, ['Languages'] = true, ['Interests'] = true }
-- Sections whose "**Label**: value" lists become skill tags / language entries.
local KEYVAL_SECTIONS = { ['Technical Skills'] = true, ['Languages'] = true }

local stringify = pandoc.utils.stringify

local function quote(s)
  return '"' .. s:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"'
end

local function to_typst(inlines)
  local out = pandoc.write(pandoc.Pandoc({ pandoc.Plain(inlines) }), 'typst')
  return '[' .. out:gsub('%s+$', '') .. ']'
end

local function blocks_to_typst(blocks)
  return pandoc.write(pandoc.Pandoc(blocks), 'typst')
end

local function is_decoration(el)
  if el.t ~= 'Str' then
    return false
  end
  if el.text == '·' or el.text == '–' then
    return true
  end
  for _, c in utf8.codes(el.text) do
    local emoji = c >= 0x1F000 or c == 0xFE0F or c == 0x200D or (c >= 0x2600 and c <= 0x27BF)
    if not emoji then
      return false
    end
  end
  return true
end

local function trim(inlines)
  while #inlines > 0 and (inlines[1].t == 'Space' or inlines[1].t == 'SoftBreak') do
    inlines:remove(1)
  end
  while #inlines > 0 and (inlines[#inlines].t == 'Space' or inlines[#inlines].t == 'SoftBreak') do
    inlines:remove(#inlines)
  end
  return inlines
end

-- Removes emoji/separators and unwraps Emph.
local function clean(inlines)
  local result = pandoc.Inlines({})
  for _, el in ipairs(inlines) do
    if el.t == 'Emph' then
      result:extend(el.content)
    elseif not is_decoration(el) then
      result:insert(el)
    end
  end
  return trim(result)
end

-- Splits inlines on the "·" separator.
local function split_dot(inlines, start)
  local parts, current = {}, pandoc.Inlines({})
  for i = start or 1, #inlines do
    local el = inlines[i]
    if el.t == 'Str' and el.text == '·' then
      table.insert(parts, clean(current))
      current = pandoc.Inlines({})
    else
      current:insert(el)
    end
  end
  table.insert(parts, clean(current))
  return parts
end

-- "**Role**  \n _dates_ · 📍 _location_"
local function parse_role(block)
  if not block or block.t ~= 'Para' then
    return nil
  end
  local c = block.content
  if #c < 3 or c[1].t ~= 'Strong' or c[2].t ~= 'LineBreak' then
    return nil
  end
  local parts = split_dot(c, 3)
  -- Drop "(3 years 11 months)"-style durations; the PDF date column is narrow.
  local dates = parts[1]
  if #dates > 0 and stringify(dates[#dates]):match('%)$') then
    for i = #dates, 1, -1 do
      if dates[i].t == 'Str' and dates[i].text:match('^%(') then
        for _ = i, #dates do
          dates:remove(i)
        end
        break
      end
    end
  end
  parts[1] = trim(dates)
  return { title = c[1].content, dates = parts[1], location = parts[2] or pandoc.Inlines({}) }
end

-- "**Degree** – Institution (year)"
local function parse_education(block)
  if block.t ~= 'Para' or block.content[1].t ~= 'Strong' then
    return nil
  end
  local rest = pandoc.Inlines({})
  for i = 2, #block.content do
    rest:insert(block.content[i])
  end
  rest = clean(rest)
  local text = stringify(rest)
  local institution, year = text:match('^(.-)%s*%((%d%d%d%d)%)$')
  if not institution then
    return nil
  end
  return string.format(
    '#education-entry(degree: %s, date: %s, institution: %s)\n',
    to_typst(block.content[1].content),
    quote(year),
    quote(institution)
  )
end

-- "**Label**: value" bullet list -> list of { label, value }
local function parse_keyvals(block)
  if block.t ~= 'BulletList' then
    return nil
  end
  local items = {}
  for _, item in ipairs(block.content) do
    local c = item[1] and item[1].content
    if #item ~= 1 or item[1].t ~= 'Plain' or #c < 3 or c[1].t ~= 'Strong' or c[2].t ~= 'Str' or c[2].text ~= ':' then
      return nil
    end
    local value = pandoc.Inlines({})
    for i = 3, #c do
      value:insert(c[i])
    end
    table.insert(items, { label = stringify(c[1].content), value = stringify(clean(value)) })
  end
  return items
end

local function render_keyvals(section, items)
  local out = {}
  if section == 'Languages' then
    for _, kv in ipairs(items) do
      table.insert(out, string.format('#language-entry(language: %s, proficiency: %s)\n', quote(kv.label), quote(kv.value)))
    end
  else
    for _, kv in ipairs(items) do
      local skills = {}
      for skill in (kv.value .. ','):gmatch('%s*(.-)%s*,') do
        if skill ~= '' then
          table.insert(skills, quote(skill))
        end
      end
      table.insert(out, '=== ' .. kv.label .. '\n')
      table.insert(
        out,
        '#skill-tags(meta.layout.accent_color, ' .. table.concat(skills, ', ') .. ')\n'
      )
    end
  end
  return table.concat(out, '\n')
end

local function render_section(title, blocks)
  local out = { '#section[\n= ' .. title .. '\n\n#v(5pt)\n' }
  local company = nil
  local pending = pandoc.Blocks({})

  local function flush()
    if #pending > 0 then
      table.insert(out, blocks_to_typst(pending))
      pending = pandoc.Blocks({})
    end
  end

  for _, block in ipairs(blocks) do
    local role = parse_role(block)
    local keyvals = KEYVAL_SECTIONS[title] and parse_keyvals(block)
    local education = parse_education(block)
    if block.t == 'Header' and block.level == 3 then
      flush()
      company = block.content
    elseif role then
      flush()
      table.insert(
        out,
        string.format(
          '#experience-entry(title: %s, date: %s, company: %s, location: %s)\n',
          to_typst(role.title),
          to_typst(role.dates),
          to_typst(company or pandoc.Inlines({})),
          to_typst(role.location)
        )
      )
    elseif keyvals then
      flush()
      table.insert(out, render_keyvals(title, keyvals))
    elseif education then
      flush()
      table.insert(out, education)
    else
      pending:insert(block)
    end
  end
  flush()
  table.insert(out, ']')
  return table.concat(out, '\n')
end

local function contact_key(url)
  if url:match('^mailto:') then
    return 'email'
  elseif url:match('linkedin%.com') then
    return 'linkedin'
  elseif url:match('github%.com') then
    return 'github'
  end
  return 'homepage'
end

local function contact_label(url)
  return (url:gsub('^mailto:', ''):gsub('^https?://', ''):gsub('^www%.', ''):gsub('/$', ''))
end

local function is_web_only(block)
  if block.t == 'HorizontalRule' then
    return true
  end
  local first = block.t == 'Para' and block.content[1]
  return first and first.t == 'RawInline' and first.format == 'html'
end

-- Whole years between a 'YYYY-MM' start month and today; mirrors the
-- yearsSince filter in eleventy.config.js.
local function years_since(since)
  local year, month = since:match('^(%d%d%d%d)-(%d%d)')
  if not year then
    error('yearsSince expects a YYYY-MM date, got: ' .. since)
  end
  local now = os.date('*t')
  return now.year - tonumber(year) - (now.month < tonumber(month) and 1 or 0)
end

-- Resolves the Liquid expressions Eleventy evaluates on the website, e.g.
-- "{{ experienceSince | yearsSince }}" (front matter key piped through a
-- filter). Pandoc splits them over several Str/Space tokens, so they are
-- joined back first. Unsupported expressions fail the build rather than
-- leaking template syntax into the PDF.
local function expand_templates(doc)
  local function eval(expr)
    local key, filter = expr:match('^%s*([%w_]+)%s*|%s*([%w_]+)%s*$')
    if filter == 'yearsSince' and doc.meta[key] then
      return tostring(years_since(stringify(doc.meta[key])))
    end
    error('Unsupported template expression in resume.md: {{' .. expr .. '}}')
  end

  return doc:walk({
    Inlines = function(inlines)
      local result = pandoc.Inlines({})
      local i = 1
      while i <= #inlines do
        local el = inlines[i]
        if el.t == 'Str' and el.text:find('{{', 1, true) then
          local text, j = el.text, i
          while not text:find('}}', 1, true) and j < #inlines do
            j = j + 1
            text = text .. stringify(inlines[j])
          end
          text = text:gsub('{{(.-)}}', eval)
          if text:find('{[{%%]') then
            error('Unresolved template syntax in resume.md: ' .. text)
          end
          result:insert(pandoc.Str(text))
          i = j + 1
        else
          result:insert(el)
          i = i + 1
        end
      end
      return result
    end,
  })
end

function Pandoc(doc)
  doc = expand_templates(doc)
  local name, subtitle, address = '', '', ''
  local info = {}
  local sections = {}
  local current = nil

  for _, block in ipairs(doc.blocks) do
    if is_web_only(block) then
      -- skip
    elseif block.t == 'Header' and block.level == 1 then
      name = stringify(block.content)
    elseif block.t == 'Header' and block.level == 2 then
      current = { title = stringify(block.content), blocks = pandoc.Blocks({}) }
      table.insert(sections, current)
    elseif current then
      current.blocks:insert(block)
    elseif block.t == 'Para' then
      -- Header area: title/location line and contact links.
      local links = {}
      block:walk({
        Link = function(link)
          table.insert(links, link.target)
        end,
      })
      if #links > 0 then
        for _, url in ipairs(links) do
          table.insert(info, string.format('%s: (link: %s, label: %s)', contact_key(url), quote(url), quote(contact_label(url))))
        end
      else
        local parts = split_dot(block.content)
        subtitle = stringify(parts[1])
        address = parts[2] and stringify(parts[2]) or ''
      end
    end
  end

  local first_name, last_name = name:match('^(%S+)%s+(.*)$')
  local left, right = {}, {}
  for _, section in ipairs(sections) do
    local is_right = RIGHT_PANE[section.title] or false
    table.insert(is_right and right or left, render_section(section.title, section.blocks))
  end

  local body = table.concat({
    '#let meta = base-meta(',
    '  first-name: ' .. quote(first_name or name) .. ',',
    '  last-name: ' .. quote(last_name or '') .. ',',
    '  subtitle: ' .. quote(subtitle) .. ',',
    '  info: (address: ' .. quote(address) .. ', ' .. table.concat(info, ', ') .. '),',
    ')',
    '',
    '#show: cv.with(',
    '  meta,',
    '  left-pane: [',
    table.concat(left, '\n'),
    '  ],',
    '  right-pane: [',
    table.concat(right, '\n'),
    '  ],',
    '  left-pane-proportion: eval(meta.layout.left_pane_width),',
    ')',
  }, '\n')

  return pandoc.Pandoc({ pandoc.RawBlock('typst', body) }, doc.meta)
end
