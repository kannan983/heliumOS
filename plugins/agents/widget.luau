-- Bar icon only, no text. Always animated, breathing white <-> a color set by
-- the highest limit in use (BANDS): green up to 33%, orange to 66%, red above.
--   idle:    the bot-id SVG breathes slowly
--   working: the WAVES glyphs cycle and breathe faster
-- Exact numbers: tooltip and panel.
-- Working = a Claude Code / Codex transcript changed in the last 24 seconds.
-- Hidden while no agent has written a record yet.

local lib = require("./lib.luau")

-- Look: change freely. WAVES = Tabler names (/icon in the launcher)
-- Idle icon: lib.ICON_SVG (icons/bot-id.svg in this plugin)
local ICON_PX = 22
local WAVES = { "wave-sine", "wave-saw-tool", "wave-square" }
local COLOR_A = "#ffffff"                            -- breathes from white to the band color
local BANDS = {                                      -- { up to this limit %, color }
  { 0.33, "#4eba65" },                               -- green
  { 0.66, "#ff9f1c" },                               -- orange
  { 1.00, "#ff5555" },                               -- red (also anything above 100%)
}
local IDLE_BREATH_S, WORK_BREATH_S = 3.0, 1.2        -- one full breath
local TICK_MS, WAVE_EVERY = 120, 3                   -- frame rate; wave glyph changes every 3 ticks
local STEPS = 12                                     -- color steps (idle SVG frames are cached per step)

local CHECK = "/usr/bin/find ~/.claude/projects ~/.codex/sessions -name '*.jsonl' -mmin -0.4 -print -quit 2>/dev/null"
local CHECK_S = 3

local active, tick, lastCheck = false, 0, 0
local colorB = BANDS[1][2]

local function rgb(c) return tonumber(c:sub(2, 3), 16), tonumber(c:sub(4, 5), 16), tonumber(c:sub(6, 7), 16) end
local function mix(a, b, t)
  local r1, g1, b1 = rgb(a)
  local r2, g2, b2 = rgb(b)
  return string.format("#%02x%02x%02x", r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t)
end

-- 0..1..0 over one breath
local function breath(period)
  return (1 - math.cos(noctalia.nowMs() / 1000 * 2 * math.pi / period)) / 2
end

local tinted = lib.tintedIcon

local function paint()
  local t = breath(active and WORK_BREATH_S or IDLE_BREATH_S)
  local color = mix(COLOR_A, colorB, math.floor(t * (STEPS - 1) + 0.5) / (STEPS - 1))
  if active then
    barWidget.setGlyphColor(color, "script")
    barWidget.setGlyph(WAVES[(tick // WAVE_EVERY) % #WAVES + 1])
  else
    local svg = tinted(color)
    if svg then barWidget.setImage(svg, false, ICON_PX) else barWidget.setGlyph("robot-face") end
  end
end

local function refreshData()
  local records = lib.load()
  barWidget.setVisible(#records > 0)
  local peak = lib.peak(records)
  local p = peak and peak.percent or 0
  colorB = BANDS[#BANDS][2]
  for _, b in ipairs(BANDS) do
    if p <= b[1] then colorB = b[2]; break end
  end
  barWidget.setText("")

  local rows = {}
  for _, rec in ipairs(records) do
    for _, lim in ipairs(rec.limits or {}) do
      table.insert(rows, { rec.name .. " · " .. lim.label, lib.pct(lim.percent) })
    end
    table.insert(rows, { rec.name .. " · today", lib.compact(rec.todayTotalTokens) .. " tokens" })
  end
  barWidget.setTooltip(rows)
  paint()
end

local function checkActivity()
  noctalia.runAsync(CHECK, function(r)
    active = (r.stdout or "") ~= ""
  end)
end

function update()
  tick += 1
  paint()
  if os.time() - lastCheck >= CHECK_S then
    lastCheck = os.time()
    checkActivity()
  end
end

noctalia.state.watch("rev", function() refreshData() end)

function onClick()
  noctalia.togglePanel("helium/agents:panel")
end

noctalia.setUpdateInterval(TICK_MS)
refreshData()
checkActivity()
