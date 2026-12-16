-- Agents panel: one tab per agent with a record; limits with reset times,
-- tokens per day (last 7 days) and tokens by model.

local lib = require("./lib.luau")

local records = {}
local selected = 1

local function section(title)
  return ui.label({ text = string.upper(title), fontSize = 12, fontWeight = "bold", color = "on_surface_variant" })
end

-- label · value on one line, a bar under it
local function meter(key, label, value, fraction, color, note)
  local head = ui.row({ gap = 8, align = "center" }, {
    ui.label({ text = label, fontSize = 15, flexGrow = 1, maxLines = 1 }),
    ui.label({ text = value, fontSize = 15, fontWeight = "bold", color = color == "error" and "error" or "on_surface" }),
  })
  local kids = { head, ui.progress({ progress = math.clamp(fraction, 0, 1), fill = color, track = "surface_variant", height = 6, radius = 3 }) }
  if note and note ~= "" then
    table.insert(kids, ui.label({ text = note, fontSize = 12, color = "on_surface_variant" }))
  end
  return ui.column({ key = key, gap = 6 }, kids)
end

local function limitsView(rec)
  local out = {}
  for i, lim in ipairs(rec.limits or {}) do
    local alarm = (lim.percent or 0) >= lib.ALARM
    table.insert(out, meter("lim" .. i, lim.label, lib.pct(lim.percent), lim.percent or 0,
      alarm and "error" or "primary/0.55", lib.resetsIn(lim.resetsAt)))
  end
  if #out == 0 then
    local why = (rec.usageStatusText ~= nil and rec.usageStatusText ~= "") and rec.usageStatusText or "No limits reported right now"
    out = { ui.label({ text = why, fontSize = 14, color = "on_surface_variant" }) }
  end
  return out
end

local function daysView(rec)
  local days, max = rec.recentDays or {}, 1
  for _, d in ipairs(days) do max = math.max(max, d.messageCount or 0) end
  local out = {}
  for i, d in ipairs(days) do
    local today = i == #days
    table.insert(out, ui.row({ key = "day" .. d.date, gap = 12, align = "center" }, {
      ui.row({ width = 90 }, { ui.label({ text = today and "Today" or d.date:sub(6), fontSize = 14, fontWeight = today and "bold" or "normal" }) }),
      ui.progress({ progress = (d.messageCount or 0) / max, fill = today and "primary/0.55" or "on_surface/0.18", track = "surface_variant", height = 6, radius = 3, flexGrow = 1 }),
      ui.row({ width = 70 }, { ui.label({ text = lib.compact(d.messageCount), fontSize = 14, fontWeight = today and "bold" or "normal" }) }),
    }))
  end
  return out
end

local function modelsView(rec)
  local list, max = {}, 1
  for name, u in pairs(rec.modelUsage or {}) do
    local total = (u.inputTokens or 0) + (u.outputTokens or 0) + (u.cacheReadInputTokens or 0) + (u.cacheCreationInputTokens or 0)
    table.insert(list, { name = name, total = total })
    max = math.max(max, total)
  end
  table.sort(list, function(a, b) return a.total > b.total end)
  local out = {}
  for _, m in ipairs(list) do
    table.insert(out, meter("model" .. m.name, m.name, lib.compact(m.total), m.total / max, "on_surface/0.25"))
  end
  if #out == 0 then out = { ui.label({ text = "No model usage recorded", fontSize = 14, color = "on_surface_variant" }) } end
  return out
end

local function render()
  if #records == 0 then
    panel.render(ui.column({ fill = "surface", padding = 24, gap = 12, flexGrow = 1 }, {
      ui.label({ text = "No agent usage yet", fontSize = 18, fontWeight = "bold" }),
      ui.label({ text = "Run helium-agent-usage, or use Claude Code / Codex once.", fontSize = 14, color = "on_surface_variant" }),
    }))
    return
  end
  selected = math.clamp(selected, 1, #records)
  local rec = records[selected]

  local tabs = {}
  for i, r in ipairs(records) do
    table.insert(tabs, ui.button({ key = "tab" .. r.id, text = r.name, controlSize = "sm",
      variant = i == selected and "outline" or "ghost", onClick = function() selected = i; render() end }))
  end

  local body = { section("Limits") }
  for _, n in ipairs(limitsView(rec)) do table.insert(body, n) end
  table.insert(body, ui.separator({ thickness = 1, color = "outline/0.35" }))
  table.insert(body, section("Tokens by day"))
  for _, n in ipairs(daysView(rec)) do table.insert(body, n) end
  table.insert(body, ui.separator({ thickness = 1, color = "outline/0.35" }))
  table.insert(body, section("Tokens by model (all time)"))
  for _, n in ipairs(modelsView(rec)) do table.insert(body, n) end

  panel.render(ui.column({ fill = "surface", padding = 24, gap = 16, flexGrow = 1 }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.image({ path = lib.tintedIcon(noctalia.getColor("on_surface")) or lib.ICON_SVG, width = 28, height = 28 }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = rec.name, fontSize = 20, fontWeight = "bold" }),
        ui.label({ text = string.format("%s plan · today %s tokens, %d prompts · %d active days",
          rec.tierLabel or "?", lib.compact(rec.todayTotalTokens), rec.todayPrompts or 0, rec.activeDays or 0),
          fontSize = 13, color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "refresh", variant = "ghost", tooltip = "Refresh now",
        onClick = function() noctalia.state.set("refresh", os.time()) end }),
    }),
    #records > 1 and ui.row({ gap = 6 }, tabs) or ui.spacer({ height = 0 }),
    ui.scroll({ flexGrow = 1, gap = 12 }, body),
  }))
end

noctalia.state.watch("rev", function()
  records = lib.load()
  render()
end)

function onOpen()
  records = lib.load()
  render()
end
