-- Theme carousel, like Omarchy's: the selected theme large in the middle, its
-- neighbours as narrow slices. Left/Right (or click a slice) to move, Enter (or
-- click the big preview) to apply, type to filter. Applying runs `helium-theme <name>`.
-- Thumbnails come from helium-import-omarchy-themes (~/.local/share/helium/theme-previews).

local PREVIEWS = noctalia.expandPath("~/.local/share/helium/theme-previews")
local BIG_W, BIG_H = 640, 360
local SLICE_W, SIDE = 80, 4         -- slice width, slices on each side
local GAP = 8

local all = {}        -- "wallpaper" + theme names
local shown = {}      -- after the filter
local sel = 1
local query = ""
local current = ""    -- active theme name, or "wallpaper"
local opens = 0

local function pretty(name)
  if name == "wallpaper" then return "From wallpaper" end
  return (name:gsub("-", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end))
end

local function filter()
  shown = {}
  local q = string.lower(query)
  for _, n in ipairs(all) do
    if q == "" or string.find(n .. " " .. string.lower(pretty(n)), q, 1, true) then table.insert(shown, n) end
  end
  sel = math.clamp(sel, 1, math.max(1, #shown))
end

local function apply()
  local name = shown[sel]
  if not name then return end
  noctalia.runAsync("helium-theme " .. name)   -- names are fixed folder names, safe to concatenate
  panel.close()
end

local function picture(name, w, h)
  if name == "wallpaper" then
    return ui.column({ width = w, height = h, radius = 10, fill = "surface_variant", align = "center", justify = "center", gap = 8 }, {
      ui.glyph({ name = "photo", size = w > 200 and 64 or 28, color = "primary" }),
      w > 200 and ui.label({ text = "Colors from your current wallpaper", fontSize = 15, color = "on_surface_variant" }) or ui.spacer({ height = 0 }),
    })
  end
  return ui.image({ path = PREVIEWS .. "/" .. name .. ".png", width = w, height = h, radius = 10, fit = "cover" })
end

local render

-- A narrow slice; empty slots keep the big preview centered
local function slice(i)
  local name = shown[i]
  if not name then return ui.spacer({ key = "gap" .. i, width = SLICE_W, height = BIG_H }) end
  return ui.column({ key = "s" .. name, opacity = 0.45, tooltip = pretty(name),
    onClick = function() sel = i; render() end }, { picture(name, SLICE_W, BIG_H) })
end

render = function()
  local strip = {}
  for i = sel - SIDE, sel - 1 do table.insert(strip, slice(i)) end
  local name = shown[sel]
  if name then
    table.insert(strip, ui.column({ key = "big", padding = 3, radius = 13, border = "primary", borderWidth = 3,
      onClick = apply, tooltip = "Apply" }, { picture(name, BIG_W, BIG_H) }))
  else
    table.insert(strip, ui.column({ width = BIG_W, height = BIG_H, align = "center", justify = "center" }, {
      ui.label({ text = "No theme matches \"" .. query .. "\"", fontSize = 16, color = "on_surface_variant" }),
    }))
  end
  for i = sel + 1, sel + SIDE do table.insert(strip, slice(i)) end

  local title = name and (pretty(name) .. ((name == current or "omarchy-" .. name == current) and "  ✓ current" or "")) or ""
  panel.render(ui.column({ fill = "surface", radius = 16, padding = 24, gap = 18, flexGrow = 1, align = "center" }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.glyph({ name = "palette", size = 24, color = "primary" }),
      ui.input({ key = "q" .. opens, value = "", placeholder = "Filter themes…", fontSize = 15, width = 360, focus = true,
        onChange = function(t) query = t; sel = 1; filter(); render() end }),
      ui.label({ text = string.format("%d / %d", name and sel or 0, #shown), fontSize = 14, color = "on_surface_variant" }),
    }),
    ui.row({ gap = GAP, align = "center" }, strip),
    ui.label({ text = title, fontSize = 20, fontWeight = "bold", color = "primary" }),
    ui.label({ text = "← →  browse    Enter  apply    Esc  close", fontSize = 13, color = "on_surface_variant" }),
  }))
end

local MOVE = { Left = -1, Right = 1, Home = -1000, End = 1000 }

function onKey(chord, pressed)
  if not pressed then return end
  if chord == "Return" or chord == "KP_Enter" then return apply() end
  if MOVE[chord] then
    sel = math.clamp(sel + MOVE[chord], 1, math.max(1, #shown))
    render()
  end
end

function onOpen()
  opens += 1
  query = ""
  all = { "wallpaper" }
  local files = noctalia.listDir(PREVIEWS) or {}
  table.sort(files)
  for _, f in ipairs(files) do
    local n = f:match("^(.+)%.png$")
    if n then table.insert(all, n) end
  end
  filter()
  render()
  -- Start on the active theme: "custom omarchy-nord" / "wallpaper m3-content"
  noctalia.runAsync("noctalia msg color-scheme-get", function(r)
    local source, id = (r.stdout or ""):match("^(%S+)%s+(%S+)")
    current = source == "wallpaper" and "wallpaper" or (id or "")
    for i, n in ipairs(shown) do
      if n == current or "omarchy-" .. n == current then sel = i end
    end
    render()
  end)
end
