-- Refreshes the usage records every 15 minutes (and on request), then tells the
-- widget and panel to re-read them through the "rev" state key.

local busy = false

local function refresh(force)
  if busy then return end
  busy = true
  noctalia.runAsync(force and "helium-agent-usage --force" or "helium-agent-usage", function()
    busy = false
    noctalia.state.set("rev", os.time())
  end)
end

noctalia.setUpdateInterval(15 * 60 * 1000)

function update()
  refresh(false)
end

-- The panel's refresh button sets "refresh"; `noctalia msg plugin helium/agents:data all refresh` works too
noctalia.state.watch("refresh", function() refresh(true) end)

function onIpc(event)
  if event == "refresh" then refresh(true) end
end

refresh(false)
