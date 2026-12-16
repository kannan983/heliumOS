-- Shared helpers for the agents widget and panel.
-- Records are written by ~/.local/bin/helium-agent-usage (collectors adapted from Omarchy).

local M = {}

M.DIR = "~/.local/state/helium/agents"
M.AGENTS = { "claude", "codex" }
M.ALARM = 0.9 -- a limit at or above 90% turns red

M.ICON_SVG = noctalia.pluginDir() .. "/icons/bot-id.svg"

-- Tabler SVGs draw in currentColor (renders black): cache a copy per "#rrggbb" color
local svgSource
function M.tintedIcon(color)
  svgSource = svgSource or noctalia.readFile(M.ICON_SVG)
  if not svgSource or not color then return nil end
  local out = noctalia.pluginDataDir() .. "/icon-" .. color:sub(2) .. ".svg"
  if not noctalia.fileExists(out) then noctalia.writeFile(out, (svgSource:gsub("currentColor", color))) end
  return out
end

function M.load()
  local out = {}
  for _, id in ipairs(M.AGENTS) do
    local raw = noctalia.readFile(noctalia.expandPath(M.DIR .. "/" .. id .. ".json"))
    local ok, rec = pcall(noctalia.json.decode, raw or "")
    if ok and type(rec) == "table" then table.insert(out, rec) end
  end
  return out
end

-- Highest limit across all agents, or nil when none report limits
function M.peak(records)
  local best
  for _, rec in ipairs(records) do
    for _, lim in ipairs(rec.limits or {}) do
      if best == nil or (lim.percent or 0) > best.percent then
        best = { percent = lim.percent or 0, label = lim.label, agent = rec.name }
      end
    end
  end
  return best
end

-- 68365810 -> "68.4M"
function M.compact(n)
  n = tonumber(n) or 0
  if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
  if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
  if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
  return tostring(math.floor(n))
end

function M.pct(p)
  return string.format("%d%%", math.floor((tonumber(p) or 0) * 100 + 0.5))
end

-- "2026-10-02T10:40:00.24+00:00" (UTC) -> unix seconds, without relying on os.date
local function daysFromCivil(y, m, d)
  y = m <= 2 and y - 1 or y
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

function M.resetsIn(iso)
  if type(iso) ~= "string" then return "" end
  local y, mo, d, h, mi, s = iso:match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then return "" end
  local at = daysFromCivil(tonumber(y), tonumber(mo), tonumber(d)) * 86400 + h * 3600 + mi * 60 + s
  local left = at - os.time()
  if left <= 0 then return "resetting" end
  local days, hours, mins = left // 86400, (left % 86400) // 3600, (left % 3600) // 60
  if days > 0 then return string.format("resets in %dd %dh", days, hours) end
  if hours > 0 then return string.format("resets in %dh %dm", hours, mins) end
  return string.format("resets in %dm", mins)
end

return M
