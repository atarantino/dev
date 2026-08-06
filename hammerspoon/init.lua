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
  ["Microsoft Edge"] = "com.microsoft.edgemac",
  ["Ghostty"] = "com.mitchellh.ghostty",
  ["Visual Studio Code"] = "com.microsoft.VSCode",
  ["Finder"] = "com.apple.finder",
  ["Microsoft Teams"] = "com.microsoft.teams2",
  ["Microsoft OneNote"] = "com.microsoft.onenote.mac",
  ["Microsoft Outlook"] = "com.microsoft.Outlook",
  ["DBeaver"] = "org.jkiss.dbeaver.core.product",
  ["Microsoft 365 Copilot"] = "com.microsoft.m365copilot",
  ["GitHub Copilot"] = "com.github.githubapp",
}

-- ----------------------------------------------------------------------------
--  App map: slot number -> app name (as shown in /Applications)
-- ----------------------------------------------------------------------------
local apps = {
  ["1"] = "Microsoft Edge",
  ["f"] = "Microsoft Edge",
  ["2"] = "Ghostty",
  ["3"] = "Visual Studio Code",
  ["5"] = "Finder",
  ["6"] = "Microsoft Teams",
  ["m"] = "Microsoft Teams",
  ["7"] = "Microsoft OneNote",
  ["8"] = "Microsoft Outlook",
  ["9"] = "DBeaver",
  ["0"] = "Microsoft 365 Copilot",
}

-- ----------------------------------------------------------------------------
--  Per-app "new window" strategies.
--  Windows' Win+Shift+N always spawns a fresh window. macOS apps vary wildly,
--  so we route each app to whatever actually works for it.
-- ----------------------------------------------------------------------------

-- 1) CLI/`open -na` apps: reliably force a brand new window/instance.
local newWindowShell = {
  ["Microsoft Edge"]      = { "open", "-na", "Microsoft Edge",      "--args", "--new-window" },
  ["Google Chrome"]      = { "open", "-na", "Google Chrome",      "--args", "--new-window" },
  ["Visual Studio Code"] = { "open", "-na", "Visual Studio Code", "--args", "-n" },
  ["Firefox"]            = { "open", "-na", "Firefox", "--args", "--new-window" },
  ["Brave Browser"]      = { "open", "-na", "Brave Browser", "--args", "--new-window" },
}

-- 2) AppleScript apps: expose a scriptable "make new window".
local newWindowAppleScript = {
  ["Terminal"] = 'tell application "Terminal" to do script ""',
  ["iTerm"]    = 'tell application "iTerm" to create window with default profile',
  ["Notes"]    = 'tell application "Notes"\nactivate\ntell application "System Events" to keystroke "n" using command down\nend tell',
}

-- 3) Fallback: apps whose new window == the standard Cmd+N menu item.
--    (Anything not in the two tables above lands here.)

-- ----------------------------------------------------------------------------
--  Core helpers
-- ----------------------------------------------------------------------------

-- Return the running app object, or nil.
local function runningApp(name)
  local bundleID = appBundleIDs[name]
  if bundleID then return hs.application.get(bundleID) end
  return hs.application.get(name) or hs.application.find(name)
end

local function launchOrFocusApp(name)
  local bundleID = appBundleIDs[name]
  if bundleID then return hs.application.launchOrFocusByBundleID(bundleID) end
  return hs.application.launchOrFocus(name)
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

hs.hotkey.bind(HYPER, "c", function()
  hs.application.launchOrFocusByBundleID("com.github.githubapp")
end)

-- Reload shortcut + confirmation toast.
hs.hotkey.bind(HYPER, "r", function() hs.reload() end)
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
