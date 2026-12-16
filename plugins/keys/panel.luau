-- Super+K keybinding list. Data comes from ~/.cache/hypr-keybinds.json, which
-- hyprland.lua rewrites on every config load: [{ section, keys, desc }, ...]

local FILE = "~/.cache/hypr-keybinds.json"
local binds = {}
local query = ""
local opens = 0
local first = 1   -- first list row shown; the arrow/page keys move it

local function load()
  local raw = noctalia.readFile(noctalia.expandPath(FILE))
  binds = raw and noctalia.json.decode(raw) or {}
end

-- Every typed word must appear in the keys, description or section
local function matches(b, q)
  local hay = string.lower(b.keys .. " " .. b.desc .. " " .. b.section)
  for word in q:gmatch("%S+") do
    if not hay:find(word, 1, true) then return false end
  end
  return true
end

local function row(b)
  return ui.row({ key = b.section .. "|" .. b.keys, gap = 24, align = "center", paddingH = 12, paddingV = 5 }, {
    -- fixed-width box so every description starts in the same column
    ui.row({ width = 340 }, {
      ui.label({ text = b.keys, fontSize = 17, fontWeight = "bold", color = "primary", maxLines = 1 }),
    }),
    ui.label({ text = b.desc, fontSize = 17, color = "on_surface", flexGrow = 1, maxLines = 1 }),
  })
end

local function heading(name)
  return ui.column({ key = "h|" .. name, paddingH = 12, paddingV = 10 }, {
    ui.label({ text = string.upper(name), fontSize = 14, fontWeight = "bold", color = "on_surface_variant" }),
  })
end

local function render()
  local q = string.lower(query)
  local items, count, last = {}, 0, nil
  for _, b in ipairs(binds) do
    if matches(b, q) then
      if b.section ~= last then
        last = b.section
        table.insert(items, heading(b.section))
      end
      table.insert(items, row(b))
      count += 1
    end
  end
  if #binds == 0 then
    items = { ui.label({ text = "No keybindings found. Save hyprland.lua once to create " .. FILE, fontSize = 15, color = "error" }) }
  elseif count == 0 then
    items = { ui.label({ text = "No match for \"" .. query .. "\"", fontSize = 15, color = "on_surface_variant" }) }
  end

  -- The scroll view can't be scrolled from code, so keyboard paging drops rows off the top
  first = math.clamp(first, 1, math.max(1, #items - 12))
  local visible = table.move(items, first, #items, 1, {})

  panel.render(ui.column({ fill = "surface", radius = 16, padding = 24, gap = 16, flexGrow = 1 }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.glyph({ name = "keyboard", size = 26, color = "primary" }),
      ui.label({ text = "Keybindings", fontSize = 22, fontWeight = "bold" }),
      ui.spacer({ flexGrow = 1 }),
      ui.label({ text = count .. " keys", fontSize = 14, color = "on_surface_variant" }),
    }),
    ui.input({
      key = "search-" .. opens, value = "", placeholder = "Search keys or actions…",
      fontSize = 16, controlSize = "lg", focus = true,
      onChange = function(text) query = text; first = 1; render() end,
    }),
    ui.separator({ thickness = 1, color = "outline" }),
    ui.scroll({ flexGrow = 1, gap = 0 }, visible),
  }))
end

local STEP = { Down = 1, Up = -1, Page_Down = 12, Page_Up = -12, Home = -100000, End = 100000 }

function onKey(chord, pressed)
  if not pressed or STEP[chord] == nil then return end
  first += STEP[chord]
  render()
end

function onOpen()
  opens += 1
  first = 1
  query = ""
  load()
  render()
end
