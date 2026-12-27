-- ============================================================================
--  Windows Taskbar Mirror for macOS  (Hammerspoon)
-- ============================================================================
--  Behavior mirrored from Windows:
--    Hyper + [1..9,0]        -> Launch if closed / Focus if open /
--                               Cycle windows if already focused.
--                               Keep tapping the number (while holding Hyper)
--                               to walk through every window of that app,
--                               exactly like holding Win and tapping the slot.
--    Hyper + Shift + [1..9]  -> ALWAYS open a new window (Win+Shift+N)
--
--  Requires a Hyper key. See the "KARABINER SETUP" note at the bottom.
--  Reload config: Hyper + R  (bound at the end of this file)
-- ============================================================================

-- Hyper = Ctrl+Alt+Cmd (Shift deliberately LEFT OUT of the Hyper mapping;
-- shifted hotkeys are bound separately below). Karabiner maps Caps Lock to
-- this combo.
local HYPER = {"ctrl", "alt", "cmd"}
local HYPER_SHIFT = {"ctrl", "alt", "cmd", "shift"}
local appBundleIDs = {
  ["Google Chrome"] = "com.google.Chrome",
  ["Google Chat"] = "com.google.Chrome.app.pommaclcbfghclhalboakcipcmmndhcj",
  ["Google Meet"] = "com.google.Chrome.app.kjgfgldnnfoeklkmfkjfagphfepbbdan",
  ["Ghostty"] = "com.mitchellh.ghostty",
  ["Cursor"] = "com.todesktop.230313mzl4w4u92",
  ["Finder"] = "com.apple.finder",
  ["Slack"] = "com.tinyspeck.slackmacgap",
  ["Notes"] = "com.apple.Notes",
  ["Mail"] = "com.apple.mail",
  ["Preview"] = "com.apple.Preview",
  ["DBeaver Community"] = "org.jkiss.dbeaver.core.product",
  ["Gemini"] = "com.google.GeminiMacOS",
  ["T3 Code (Beta)"] = "com.t3tools.t3code",
}

-- ----------------------------------------------------------------------------
--  App map: slot number -> app name (as shown in /Applications)
-- ----------------------------------------------------------------------------
local apps = {
  ["1"] = "Google Chrome",
  ["f"] = "Google Chrome",
  ["g"] = "Google Chat",
  ["v"] = "Google Meet",
  ["2"] = "Ghostty",
  ["3"] = "Cursor",
  ["c"] = "T3 Code (Beta)",
  ["5"] = "Finder",
  ["6"] = "Slack",
  ["m"] = "Slack",
  ["7"] = "Notes",
  ["8"] = "Mail",
  ["p"] = "Preview",
  ["9"] = "DBeaver Community",
  ["0"] = "Gemini",
}

-- ----------------------------------------------------------------------------
--  Per-app "new window" strategies.
--  Windows' Win+Shift+N always spawns a fresh window. macOS apps vary wildly,
--  so we route each app to whatever actually works for it.
-- ----------------------------------------------------------------------------

-- 1) CLI/`open -na` apps: reliably force a brand new window/instance.
local newWindowShell = {
  ["Google Chrome"] = { "open", "-na", "Google Chrome", "--args", "--new-window" },
  ["Google Chat"]   = { "open", "-na", "Google Chat" },
  ["Google Meet"]   = { "open", "-na", "Google Meet" },
  ["Gemini"]        = { "open", "-na", "Gemini" },
  ["Cursor"]        = { "open", "-na", "Cursor",        "--args", "-n" },
  ["T3 Code (Beta)"] = { "open", "-na", "T3 Code (Beta)" },
  ["Firefox"]       = { "open", "-na", "Firefox",       "--args", "--new-window" },
  ["Brave Browser"] = { "open", "-na", "Brave Browser", "--args", "--new-window" },
}

-- 2) AppleScript apps: expose a scriptable "make new window".
local newWindowAppleScript = {
  ["Terminal"] = 'tell application "Terminal" to do script ""',
  ["iTerm"]    = 'tell application "iTerm" to create window with default profile',
  ["Notes"]    = 'tell application "Notes"\nactivate\ntell application "System Events" to keystroke "n" using command down\nend tell',
  ["Mail"]     = 'tell application "Mail"\nactivate\nmake new outgoing message with properties {visible:true}\nend tell',
}

-- 3) Fallback: apps whose new window == the standard Cmd+N menu item.
--    (Anything not in the two tables above lands here.)

-- ----------------------------------------------------------------------------
--  Core helpers
-- ----------------------------------------------------------------------------

-- Return the running app object, or nil.
local function runningApp(name)
  -- Bundle id, then exact app name. hs.application.get/find also match window
  -- titles, so a closed Mail app was resolving to whatever window contained
  -- "mail" (Gmail, for example) and the shortcut never launched Mail.
  local bundleID = appBundleIDs[name]
  if bundleID then
    local matches = hs.application.applicationsForBundleID(bundleID)
    if matches and matches[1] then return matches[1] end
  end
  for _, app in ipairs(hs.application.runningApplications()) do
    if app:name() == name then return app end
  end
end

local function launchOrFocusApp(name)
  local bundleID = appBundleIDs[name]
  local launched = bundleID and hs.application.launchOrFocusByBundleID(bundleID)
  if not launched then
    launched = hs.application.launchOrFocus(name)
  end
  if not launched then
    hs.task.new("/usr/bin/open", nil, {"-a", name}):start()
  end
  hs.timer.doAfter(0.3, function()
    local app = runningApp(name)
    if not app then return end
    app:activate(true)
    local win = app:mainWindow() or app:focusedWindow()
    if win then win:focus() end
  end)
  return true
end

-- Standard-window filter (skips panels, dialogs, off-screen ghosts).
-- Sorted by window id so the cycle order is STABLE across taps — this is the
-- key to Windows-style "hold the key, keep tapping the number" cycling.
local function realWindows(app)
  if not app then return {} end
  local out = {}
  for _, w in ipairs(app:allWindows()) do
    if w:isStandard() and w:isVisible() then
      table.insert(out, w)
    end
  end
  table.sort(out, function(a, b) return a:id() < b:id() end)
  return out
end

local function openStandardNewWindow(name, onlyIfNeeded)
  launchOrFocusApp(name)
  local delay = name == "Finder" and 0.3 or 0.15
  hs.timer.doAfter(delay, function()
    local a = runningApp(name)
    if not a then return end
    a:activate(true)
    if name == "Finder" then
      if not onlyIfNeeded or #realWindows(a) == 0 then
        hs.eventtap.keyStroke({"cmd"}, "n", 0, a)
      end
    elseif not a:selectMenuItem({"File", "New Window"}) then
      hs.eventtap.keyStroke({"cmd"}, "n", 0, a)
    end
  end)
end

-- LAUNCH / FOCUS / CYCLE  (the Win+N single-press behavior)
local function launchFocusCycle(name)
  local app = runningApp(name)
  local visibleWindows = app and realWindows(app) or {}

  -- Not running or without a usable window -> launch it. Finder can be
  -- running with zero visible standard windows, so open one in that case.
  if not app or #visibleWindows == 0 then
    if name == "Finder" then
      openStandardNewWindow(name, true)
    else
      launchOrFocusApp(name)
    end
    return
  end
  local frontApp = hs.application.frontmostApplication()
  local frontApp = hs.application.frontmostApplication()

  -- Already the frontmost app -> cycle to its NEXT window.
  -- Because realWindows() is id-sorted, "next" is deterministic, so holding
  -- Hyper and tapping the number repeatedly walks 1 -> 2 -> 3 -> ... -> 1.
  if frontApp and frontApp:name() == app:name() then
    local wins = realWindows(app)
    if #wins > 1 then
      local focused = hs.window.focusedWindow()
      local idx = 1
      if focused then
        for i, w in ipairs(wins) do
          if w:id() == focused:id() then idx = i; break end
        end
      end
      wins[(idx % #wins) + 1]:focus()   -- wrap around to the start
    else
      app:hide()                        -- singleton -> hide it; next press restores it
    end
    return
  end

  -- Running but in the background -> bring it forward.
  app:activate(true)
  local fw = app:focusedWindow() or visibleWindows[1]
  if fw then fw:focus() end
end

-- FORCE NEW WINDOW  (the Win+Shift+N behavior)
local function newWindow(name)
  -- Strategy 1: shell / open -na
  if newWindowShell[name] then
    local args = {}
    for i = 2, #newWindowShell[name] do args[#args + 1] = newWindowShell[name][i] end
    hs.task.new("/usr/bin/" .. newWindowShell[name][1], nil, args):start()
    hs.timer.doAfter(0.15, function()
      local a = runningApp(name)
      if a then
        a:activate(true)
        local wins = realWindows(a)
        if #wins > 0 then wins[#wins]:focus() end
      end
    end)
    return
  end

  -- Strategy 2: AppleScript
  if newWindowAppleScript[name] then
    hs.osascript.applescript(newWindowAppleScript[name])
    local a = runningApp(name); if a then a:activate(true) end
    return
  end

  -- Strategy 3: fallback -> ensure app is up, then File -> New Window (or Cmd+N).
  openStandardNewWindow(name)
end

-- ----------------------------------------------------------------------------
--  Bind everything
-- ----------------------------------------------------------------------------
--  Hammerspoon hotkeys use exact modifier sets, so bind plain Hyper and
--  Hyper+Shift separately. Shift remains outside the Karabiner Hyper mapping.
-- ----------------------------------------------------------------------------
for key, app in pairs(apps) do
  hs.hotkey.bind(HYPER, key, function()
    launchFocusCycle(app)     -- Hyper+N -> launch / focus / cycle windows
  end)
  hs.hotkey.bind(HYPER_SHIFT, key, function()
    newWindow(app)            -- Hyper+Shift+N -> force a brand-new window
  end)
end

-- ----------------------------------------------------------------------------
--  Vertical Thirds Window Snapping (portrait monitor friendly)
-- ----------------------------------------------------------------------------
--  Divides the focused window's current screen usable area (screen:frame(),
--  respecting menu bar and Dock insets) into three equal horizontal bands:
--    span = 1 (default):
--      index = 0 -> Top 1/3
--      index = 1 -> Middle 1/3
--      index = 2 -> Bottom 1/3
--    span = 2:
--      index = 0 -> Top 2/3
--      index = 1 -> Bottom 2/3
--
--  To customize keybindings, edit `verticalThirdsBindings` below.
--  Also exposed globally as `snapVerticalThird(index, span)` (for `hs -c`) and
--  via `hammerspoon://vertical-third?index=0|1|2[&span=1|2]` (for Raycast).
-- ----------------------------------------------------------------------------
require("hs.ipc") -- Enables the `hs` CLI (e.g. `hs -c 'hs.reload()'`)

local verticalThirdsBindings = {
  { mods = HYPER,       key = "u", index = 0, span = 1 }, -- Top 1/3
  { mods = HYPER,       key = "i", index = 1, span = 1 }, -- Middle 1/3
  { mods = HYPER,       key = "o", index = 2, span = 1 }, -- Bottom 1/3
  { mods = HYPER_SHIFT, key = "u", index = 0, span = 2 }, -- Top 2/3
  { mods = HYPER_SHIFT, key = "o", index = 1, span = 2 }, -- Bottom 2/3
}

function snapVerticalThird(index, span)
  span = span or 1
  if (span ~= 1 and span ~= 2) or (index ~= 0 and index ~= 1 and index ~= 2) then return end
  if index + span > 3 then return end

  local win = hs.window.focusedWindow()
  if not win then return end

  local screen = win:screen()
  if not screen then return end

  -- Use screen:frame() (not fullFrame()) to respect menu bar and Dock insets.
  local f = screen:frame()
  local bandHeight = math.floor(f.h / 3)
  local y = f.y + (index * bandHeight)
  -- Give any 1-2px division remainder to bands touching the bottom edge so all
  -- combinations (1/3+1/3+1/3, 2/3+1/3, 1/3+2/3) tile flush with zero gap.
  local h = (index + span == 3) and (f.y + f.h - y) or (span * bandHeight)

  win:setFrame({ x = f.x, y = y, w = f.w, h = h }, 0)
end

for _, binding in ipairs(verticalThirdsBindings) do
  hs.hotkey.bind(binding.mods, binding.key, function()
    snapVerticalThird(binding.index, binding.span)
  end)
end

-- ----------------------------------------------------------------------------
--  Windows-style Arrow Window Snapping (halves, 4 corners, maximize, restore)
-- ----------------------------------------------------------------------------
--  Super+Left / Super+Right         -> Left / Right half
--  Super+Left  then Super+Up / Down -> Top-Left / Bottom-Left corner (landscape)
--  Super+Right then Super+Up / Down -> Top-Right / Bottom-Right corner (landscape)
--  Super+Up   (standalone)          -> Maximize
--  Super+Down (standalone)          -> Restore previous size, or minimize
local CORNER_SEQUENCE_WINDOW = 1.5
local lastSideSnap = nil
local savedFrames = {}
local lastAppliedFrames = {}

local function framesClose(a, b)
  if not a or not b then return false end
  return math.abs(a.x - b.x) <= 4
    and math.abs(a.y - b.y) <= 4
    and math.abs(a.w - b.w) <= 4
    and math.abs(a.h - b.h) <= 4
end

local function applySnapFrame(win, screenFrame, target)
  local winId = win:id()
  local cur = win:frame()
  if not framesClose(cur, lastAppliedFrames[winId]) and not framesClose(cur, screenFrame) then
    savedFrames[winId] = cur
  end
  win:setFrame(target, 0)
  lastAppliedFrames[winId] = target
end

local function snapSide(side)
  local win = hs.window.focusedWindow()
  if not win then return end
  local screen = win:screen()
  if not screen then return end
  local f = screen:frame()
  local halfW = math.floor(f.w / 2)
  local target = side == "left"
    and { x = f.x, y = f.y, w = halfW, h = f.h }
    or  { x = f.x + halfW, y = f.y, w = f.w - halfW, h = f.h }
  applySnapFrame(win, f, target)
  lastSideSnap = { winId = win:id(), side = side, at = hs.timer.secondsSinceEpoch() }
end

local function snapCorner(win, f, side, vertical)
  local halfW = math.floor(f.w / 2)
  local halfH = math.floor(f.h / 2)
  local x = side == "left" and f.x or (f.x + halfW)
  local w = side == "left" and halfW or (f.w - halfW)
  local y = vertical == "top" and f.y or (f.y + halfH)
  local h = vertical == "top" and halfH or (f.h - halfH)
  applySnapFrame(win, f, { x = x, y = y, w = w, h = h })
end

local function recentSideFor(win)
  if not lastSideSnap then return nil end
  local now = hs.timer.secondsSinceEpoch()
  local side = (lastSideSnap.winId == win:id() and (now - lastSideSnap.at) <= CORNER_SEQUENCE_WINDOW)
    and lastSideSnap.side
    or nil
  lastSideSnap = nil
  return side
end

local function snapUp()
  local win = hs.window.focusedWindow()
  if not win then return end
  local screen = win:screen()
  if not screen then return end
  local f = screen:frame()
  local side = recentSideFor(win)
  if side and f.w > f.h then
    snapCorner(win, f, side, "top")
  else
    applySnapFrame(win, f, f)
  end
end

local function snapDown()
  local win = hs.window.focusedWindow()
  if not win then return end
  local screen = win:screen()
  if not screen then return end
  local f = screen:frame()
  local side = recentSideFor(win)
  if side and f.w > f.h then
    snapCorner(win, f, side, "bottom")
    return
  end

  local winId = win:id()
  local cur = win:frame()
  if savedFrames[winId] and (framesClose(cur, lastAppliedFrames[winId]) or framesClose(cur, f)) then
    win:setFrame(savedFrames[winId], 0)
    savedFrames[winId] = nil
    lastAppliedFrames[winId] = nil
  elseif framesClose(cur, f) then
    local w = math.floor(f.w * 0.75)
    local h = math.floor(f.h * 0.75)
    win:setFrame({
      x = f.x + math.floor((f.w - w) / 2),
      y = f.y + math.floor((f.h - h) / 2),
      w = w,
      h = h,
    }, 0)
    lastAppliedFrames[winId] = nil
  else
    win:minimize()
  end
end

hs.hotkey.bind(HYPER, "left",  function() snapSide("left") end)
hs.hotkey.bind(HYPER, "right", function() snapSide("right") end)
hs.hotkey.bind(HYPER, "up",    snapUp)
hs.hotkey.bind(HYPER, "down",  snapDown)

hs.urlevent.bind("vertical-third", function(_, params)
  local idx = tonumber(params and params.index)
  local span = tonumber(params and params.span) or 1
  if not idx then return end
  local win = hs.window.focusedWindow()
  if win and win:application() and win:application():bundleID() == "com.raycast.macos" then
    hs.timer.doAfter(0.1, function() snapVerticalThird(idx, span) end)
  else
    snapVerticalThird(idx, span)
  end
end)

-- Reload shortcut + confirmation toast.
hs.hotkey.bind(HYPER, "r", function() hs.reload() end)
hs.autoLaunch(true)
hs.alert.show("Windows Mirror loaded ✅")

-- ============================================================================
--  KARABINER SETUP (do this once, or the modifiers above won't work cleanly)
-- ============================================================================
--  Recommended Hyper = Ctrl+Alt+Cmd (leave Shift OUT so the shifted bindings
-- above remain distinct). Then update HYPER above to {"ctrl","alt","cmd"}.
--
--  In Karabiner-Elements > Complex Modifications, add a rule:
--    Caps Lock  ->  Left Ctrl + Left Alt + Left Cmd  (when held)
--    Caps Lock  ->  Escape                            (when tapped alone)
--
--  If you'd rather not install Karabiner, replace HYPER with a simple combo
--  like {"ctrl","alt"} — but you'll lose the zero-conflict guarantee.
-- ============================================================================
