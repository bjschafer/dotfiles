require("hs.ipc")

hs.window.animationDuration = 0
hs.dockIcon(false)
hs.autoLaunch(true)

local layouts = require("layouts")
local mods = { "ctrl", "alt", "cmd" }

-- Unit rects: x, y, width, height as fractions of the screen, origin top left.
local actions = {
  { title = "Top third",            key = "1",      unit = { 0, 0, 1, 1 / 3 } },
  { title = "Middle third",         key = "2",      unit = { 0, 1 / 3, 1, 1 / 3 } },
  { title = "Bottom third",         key = "3",      unit = { 0, 2 / 3, 1, 1 / 3 } },
  { title = "-" },
  { title = "Left half",            key = "left",   unit = { 0, 0, 0.5, 1 } },
  { title = "Right half",           key = "right",  unit = { 0.5, 0, 0.5, 1 } },
  { title = "Fill screen",          key = "return", unit = { 0, 0, 1, 1 } },
  { title = "-" },
  { title = "Top left quarter",     key = "u",      unit = { 0, 0, 0.5, 0.5 } },
  { title = "Top right quarter",    key = "i",      unit = { 0.5, 0, 0.5, 0.5 } },
  { title = "Bottom left quarter",  key = "j",      unit = { 0, 0.5, 0.5, 0.5 } },
  { title = "Bottom right quarter", key = "k",      unit = { 0.5, 0.5, 0.5, 0.5 } },
  { title = "-" },
  { title = "Pick from grid…",      key = "g",      grid = true },
  { title = "-" },
  { title = "Save layout",          key = "s",      run = layouts.save },
  { title = "Restore layout",       key = "r",      run = layouts.restore },
}

hs.grid.setMargins({ 0, 0 })

local function showGrid()
  for _, screen in ipairs(hs.screen.allScreens()) do
    local frame = screen:fullFrame()
    hs.grid.setGrid(frame.h > frame.w and "2x3" or "6x4", screen)
  end
  hs.grid.show()
end

local function perform(action, win)
  if action.run then return action.run() end
  win = win or hs.window.focusedWindow()
  if not win then return end
  if action.grid then
    win:focus()
    showGrid()
  else
    win:moveToUnit(action.unit)
  end
end

local function menuFor(win)
  local items = {}
  for _, action in ipairs(actions) do
    items[#items + 1] = {
      title = action.title,
      fn = action.title ~= "-" and function() perform(action, win) end or nil,
    }
  end
  return items
end

for _, action in ipairs(actions) do
  if action.key then
    hs.hotkey.bind(mods, action.key, function() perform(action) end)
  end
end

-- Globals, because Hammerspoon garbage-collects watchers and menus held only by locals.
menu = hs.menubar.new():setTitle("▦"):setMenu(function() return menuFor() end)
popup = hs.menubar.new(false)

-- Right-clicking a window's green button opens the same menu for that window.
greenButton = hs.eventtap.new({ hs.eventtap.event.types.rightMouseDown }, function(event)
  local point = event:location()
  local element = hs.axuielement.systemElementAtPosition(point)
  local subrole = element and element:attributeValue("AXSubrole")
  if subrole ~= "AXFullScreenButton" and subrole ~= "AXZoomButton" then return false end
  local axWindow = element:attributeValue("AXWindow")
  local win = axWindow and axWindow:asHSWindow()
  if not win then return false end
  -- popupMenu blocks until the menu closes, which would stall the event tap.
  hs.timer.doAfter(0, function()
    popup:setMenu(menuFor(win))
    popup:popupMenu(point)
  end)
  return true
end):start()

layouts.start()
