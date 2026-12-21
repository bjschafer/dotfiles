-- Saves window positions per set of connected displays and puts them back when
-- that set of displays returns.
local M = {}

local path = hs.configdir .. "/layouts.json"
local settleSeconds = 3

local function displays()
  local names = {}
  for _, screen in ipairs(hs.screen.allScreens()) do
    names[#names + 1] = screen:name()
  end
  table.sort(names)
  return table.concat(names, " + ")
end

local function load()
  return hs.fs.attributes(path) and hs.json.read(path) or {}
end

local function liveWindows()
  local found = {}
  for _, win in ipairs(hs.window.visibleWindows()) do
    local app = win:application()
    local bundle = app and app:bundleID()
    if bundle and win:isStandard() and not win:isFullScreen() then
      local unit = win:screen():toUnitRect(win:frame())
      found[#found + 1] = {
        win = win,
        -- Apps change the case of their bundle ID between releases; Telegram did.
        bundle = bundle:lower(),
        pid = app:pid(),
        id = win:id(),
        title = win:title(),
        screen = win:screen():name(),
        unit = { x = unit.x, y = unit.y, w = unit.w, h = unit.h },
      }
    end
  end
  return found
end

local function words(title)
  local set, count = {}, 0
  for word in title:lower():gmatch("%w+") do
    if not set[word] then
      set[word], count = true, count + 1
    end
  end
  return set, count
end

-- Browser titles change constantly, so the window ID wins while the app is still
-- running, then an exact title, then whichever title shares the most words.
local function score(saved, live)
  if saved.id == live.id and saved.pid == live.pid then return 3 end
  if saved.title == live.title then return 2 end
  local a, countA = words(saved.title)
  local b, countB = words(live.title)
  local shared = 0
  for word in pairs(a) do
    if b[word] then shared = shared + 1 end
  end
  return shared / math.max(countA, countB, 1)
end

function M.match(saved, live)
  local pairsFound = {}
  for s, slot in ipairs(saved) do
    for l, window in ipairs(live) do
      if slot.bundle == window.bundle then
        pairsFound[#pairsFound + 1] = { s = s, l = l, score = score(slot, window) }
      end
    end
  end
  table.sort(pairsFound, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if a.s ~= b.s then return a.s < b.s end
    return a.l < b.l
  end)
  local slotFor, used = {}, {}
  for _, pair in ipairs(pairsFound) do
    if not slotFor[pair.l] and not used[pair.s] then
      slotFor[pair.l], used[pair.s] = saved[pair.s], true
    end
  end
  return slotFor
end

function M.save()
  local all, key = load(), displays()
  local saved, open = {}, {}
  for _, window in ipairs(liveWindows()) do
    window.win = nil
    open[window.bundle] = true
    saved[#saved + 1] = window
  end
  -- Keep the spots of apps that have no window open right now.
  for _, slot in ipairs(all[key] or {}) do
    if not open[slot.bundle] then saved[#saved + 1] = slot end
  end
  all[key] = saved
  hs.json.write(all, path, true, true)
  hs.alert.show("Layout saved")
end

local function apply()
  local saved = load()[displays()]
  if not saved then return false end
  -- hs.screen.find treats names as Lua patterns, so "Built-in" would not match.
  local screens = {}
  for _, screen in ipairs(hs.screen.allScreens()) do screens[screen:name()] = screen end
  local live = liveWindows()
  for l, slot in pairs(M.match(saved, live)) do
    local screen = screens[slot.screen]
    if screen then live[l].win:setFrame(screen:fromUnitRect(hs.geometry(slot.unit))) end
  end
  return true
end

function M.restore()
  hs.alert.show(apply() and "Layout restored" or "No layout saved for these displays")
end

function M.start()
  local last, pending = displays(), false

  local function applyPending()
    if not pending or hs.caffeinate.sessionProperties().CGSSessionScreenIsLocked then return end
    pending = false
    apply()
  end

  M.settle = hs.timer.delayed.new(settleSeconds, applyPending)

  -- This also fires for Dock and resolution changes, which must not move windows.
  -- A display that drops out and returns within the settle time still counts.
  M.screens = hs.screen.watcher.new(function()
    local now = displays()
    if now ~= last then
      last, pending = now, true
    end
    if pending then M.settle:start() end
  end):start()

  M.unlock = hs.caffeinate.watcher.new(function(event)
    if event == hs.caffeinate.watcher.screensDidUnlock and pending then M.settle:start() end
  end):start()
end

return M
