-- Wallpaper carousel, same look as the theme carousel (plugins/themes): the selected
-- wallpaper large in the middle, its neighbours as narrow slices. Left/Right (or click a
-- slice) to move (hold to scroll), Enter (or click the big one) to set it on all screens,
-- type to filter. Enter keeps the colours, Shift+Enter also takes them from the wallpaper.
-- Each mode remembers its wallpaper and colours (helium-mode saves them when you leave).
-- Images: ~/Pictures/Wallpapers/{mine,modes,omarchy}; thumbnails from helium-wall-thumbs.
-- Tab = Online: Wallhaven via helium-wall-get (type words + Enter to search, Enter again on a
-- result downloads it into mine/ and sets it).

local BIG_W, BIG_H = 640, 360
local SLICE_W, SIDE = 80, 4         -- slice width, slices on each side
local GAP = 8

local all = {}        -- { thumb, path, name } (online: { thumb, id, name })
local shown = {}      -- after the filter
local sel = 1
local query = ""
local current = ""    -- wallpaper path now on screen
local opens = 0
local online = false
local searched = nil  -- online: the words of the results shown
local status = ""     -- online: shown instead of the strip when there are no results

local function filter()
  if online then shown = all; return end
  shown = {}
  local q = string.lower(query)
  for _, w in ipairs(all) do
    if q == "" or string.find(string.lower(w.name), q, 1, true) then table.insert(shown, w) end
  end
  sel = math.clamp(sel, 1, math.max(1, #shown))
end

local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

local function setWallpaper(path, colours)
  local set = "noctalia msg wallpaper-set " .. quote(path)
  -- colours first: with the scheme on "wallpaper", the new wallpaper then regenerates them
  noctalia.runAsync(colours and "helium-theme wallpaper >/dev/null; " .. set or set)
  panel.close()
end

local render

local function search()
  searched, status, all, sel = query, "Searching Wallhaven…", {}, 1
  filter(); render()
  local q = query
  noctalia.runAsync("helium-wall-get search " .. quote(q), function(r)
    if not online or searched ~= q then return end   -- a newer search is running
    for thumb, id, name in (r.stdout or ""):gmatch("([^\t\n]+)\t([^\t\n]+)\t([^\n]+)") do
      table.insert(all, { thumb = thumb, id = id, name = name })
    end
    status = r.exitCode ~= 0 and "Wallhaven not reachable" or "Nothing found"
    filter(); render()
  end)
end

local function apply(colours)
  local w = shown[sel]
  if not w then return end
  if not online then return setWallpaper(w.path, colours) end
  status, all = "Downloading " .. w.name .. "…", {}
  filter(); render()
  noctalia.runAsync("helium-wall-get get " .. quote(w.id), function(r)
    local path = (r.stdout or ""):match("^([^\n]+)")
    if path then return setWallpaper(path, colours) end
    status = "Download failed"
    render()
  end)
end

-- A narrow slice; empty slots keep the big preview centered
local function slice(i)
  local w = shown[i]
  if not w then return ui.spacer({ key = "gap" .. i, width = SLICE_W, height = BIG_H }) end
  return ui.column({ key = "s" .. (w.path or w.id), opacity = 0.45, tooltip = w.name,
    onClick = function() sel = i; render() end },
    { ui.image({ path = w.thumb, width = SLICE_W, height = BIG_H, radius = 10, fit = "cover" }) })
end

render = function()
  local strip = {}
  for i = sel - SIDE, sel - 1 do table.insert(strip, slice(i)) end
  local w = shown[sel]
  if w then
    table.insert(strip, ui.column({ key = "big", padding = 3, radius = 13, border = "primary", borderWidth = 3,
      onClick = function() apply(false) end, tooltip = "Set wallpaper" },
      { ui.image({ path = w.thumb, width = BIG_W, height = BIG_H, radius = 10, fit = "cover" }) }))
  else
    table.insert(strip, ui.column({ width = BIG_W, height = BIG_H, align = "center", justify = "center" }, {
      ui.label({ text = online and status or #all == 0 and "Loading…" or ("No wallpaper matches \"" .. query .. "\""),
        fontSize = 16, color = "on_surface_variant" }),
    }))
  end
  for i = sel + 1, sel + SIDE do table.insert(strip, slice(i)) end

  local title = w and (w.name .. (w.path and w.path == current and "  ✓ current" or "")) or ""
  if online and searched ~= query then title = "Enter  search Wallhaven for \"" .. query .. "\"" end
  panel.render(ui.column({ fill = "surface", radius = 16, padding = 24, gap = 18, flexGrow = 1, align = "center" }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.glyph({ name = online and "world-download" or "photo", size = 24, color = "primary" }),
      ui.input({ key = "q" .. opens .. tostring(online), value = "", fontSize = 15, width = 360, focus = true,
        placeholder = online and "Search Wallhaven…  (Enter)" or "Filter wallpapers…",
        onChange = function(t)
          query = t
          if online then render() else sel = 1; filter(); render() end
        end }),
      ui.label({ text = string.format("%d / %d", w and sel or 0, #shown), fontSize = 14, color = "on_surface_variant" }),
    }),
    ui.row({ gap = GAP, align = "center" }, strip),
    ui.label({ text = title, fontSize = 20, fontWeight = "bold", color = "primary" }),
    ui.label({ text = (online and "Tab  my wallpapers" or "Tab  online") .. "    ← →  browse    Enter  "
      .. (online and "download + set" or "wallpaper") .. "    Shift+Enter  + colours    Esc  close",
      fontSize = 13, color = "on_surface_variant" }),
  }))
end

local MOVE = { Left = -1, Right = 1, Home = -1000, End = 1000 }

local REPEAT_DELAY, REPEAT_MS = 350, 60   -- the panel gets no key repeats: hold = frame ticks
local held, nextStep = nil, 0

local function step(d)
  sel = math.clamp(sel + d, 1, math.max(1, #shown))
  render()
end

function onFrameTick()
  local now = noctalia.nowMs()
  if held and now >= nextStep then
    nextStep = now + REPEAT_MS
    step(held)
  end
end

local function hold(d)
  held = d
  nextStep = noctalia.nowMs() + REPEAT_DELAY
  panel.setNeedsFrameTick(d ~= nil)
end

function onKey(chord, pressed)
  if chord == "Left" or chord == "Right" then
    hold(pressed and MOVE[chord] or nil)
    if pressed then step(MOVE[chord]) end
    return
  end
  if not pressed then return end
  hold(nil)
  if chord == "Tab" then online = not online; return onOpen(true) end
  if online and searched ~= query and (chord == "Return" or chord == "KP_Enter") then return search() end
  if chord == "Return" or chord == "KP_Enter" then return apply(false) end
  if chord == "Shift+Return" or chord == "Shift+KP_Enter" then return apply(true) end
  if MOVE[chord] then step(MOVE[chord]) end
end

function onOpen(tab)
  if not tab then online = false end
  opens += 1
  hold(nil)
  query = ""
  all = {}
  if online then return search() end   -- empty search = Wallhaven top list
  filter()
  render()
  -- Start on the wallpaper now on screen
  noctalia.runAsync("noctalia msg wallpaper-get; helium-wall-thumbs", function(r)
    local out = r.stdout or ""
    current = out:match("^([^\n]*)") or ""
    -- one cheap pass: Noctalia stops callbacks that use too much CPU
    sel = 1
    for thumb, path, name in out:gmatch("([^\t\n]+)\t([^\t\n]+)\t([^\n]+)") do
      table.insert(all, { thumb = thumb, path = path, name = name })
      if path == current then sel = #all end
    end
    shown = all
    render()
  end)
end
