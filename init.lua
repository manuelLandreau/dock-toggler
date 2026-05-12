-- Windows-style Dock toggle for macOS
--
-- Click a Dock icon → toggle the app:
--   - app is frontmost   → hide it
--   - app is hidden/back → bring it forward (native macOS behavior)
--
-- We do NOT consume the click. Letting macOS process the click normally is a
-- no-op when the app is already frontmost, and our :hide() call wins. This
-- keeps the eventtap callback fast and avoids interfering with normal Dock
-- behavior for non-frontmost icons.

local function log(...) print("[docktoggle]", ...) end

------------------------------------------------------------------------------
-- Dock item enumeration (direct, no recursion)
------------------------------------------------------------------------------

local function dockItems()
    local dockApp = hs.application.find("com.apple.dock")
    if not dockApp then return {} end
    local axApp = hs.axuielement.applicationElement(dockApp)
    if not axApp then return {} end
    local topChildren = axApp:attributeValue("AXChildren")
    if not topChildren or not topChildren[1] then return {} end
    local list = topChildren[1]:attributeValue("AXChildren") or {}
    local items = {}
    for _, item in ipairs(list) do
        local ok, role = pcall(function() return item:attributeValue("AXRole") end)
        if ok and role == "AXDockItem" then table.insert(items, item) end
    end
    return items
end

local function safeAttr(elem, name)
    local ok, val = pcall(function() return elem:attributeValue(name) end)
    return ok and val or nil
end

local function pointInFrame(p, f)
    return p.x >= f.x and p.x <= (f.x + f.w)
       and p.y >= f.y and p.y <= (f.y + f.h)
end

local function urlToPath(u)
    if type(u) == "table" then
        if u.filePath then return u.filePath end
        if u.url then u = u.url end
    end
    if type(u) ~= "string" then return nil end
    local path = u:gsub("^file://", ""):gsub("/$", "")
    path = path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    return path
end

local function appForPath(path)
    if not path then return nil end
    for _, app in ipairs(hs.application.runningApplications()) do
        local ok, p = pcall(function() return app:path() end)
        if ok and p == path then return app end
    end
    return nil
end

-- Diagnostic helper, callable from the Console.
function print_dock()
    local items = dockItems()
    log(string.format("found %d dock items", #items))
    for i, item in ipairs(items) do
        local f = safeAttr(item, "AXFrame")
        local t = safeAttr(item, "AXTitle")
        local fs = f and string.format("(%.0f,%.0f %.0fx%.0f)", f.x, f.y, f.w, f.h) or "nil"
        log(string.format("  [%d] %s frame=%s", i, tostring(t), fs))
    end
end

------------------------------------------------------------------------------
-- Eventtap with auto-recovery from system-disabled state
------------------------------------------------------------------------------

local TAP_DISABLED_TIMEOUT = hs.eventtap.event.types.tapDisabledByTimeout
local TAP_DISABLED_USERINPUT = hs.eventtap.event.types.tapDisabledByUserInput
local LEFT_MOUSE_DOWN = hs.eventtap.event.types.leftMouseDown

local clickTap
clickTap = hs.eventtap.new({LEFT_MOUSE_DOWN, TAP_DISABLED_TIMEOUT, TAP_DISABLED_USERINPUT}, function(event)
    local t = event:getType()
    if t == TAP_DISABLED_TIMEOUT or t == TAP_DISABLED_USERINPUT then
        log("eventtap disabled by system — restarting")
        clickTap:start()
        return false
    end

    local p = event:location()

    local matched
    for _, item in ipairs(dockItems()) do
        local frame = safeAttr(item, "AXFrame")
        if frame and pointInFrame(p, frame) then matched = item; break end
    end
    if not matched then return false end

    local app = appForPath(urlToPath(safeAttr(matched, "AXURL")))
    if not app then return false end

    local current = hs.application.frontmostApplication()
    if not current or current:pid() ~= app:pid() then return false end

    -- App is frontmost — we are going to hide it. Consume the click so the
    -- Dock doesn't race us by re-activating the app. Defer the hide to the
    -- next runloop tick so the eventtap callback returns promptly.
    hs.timer.doAfter(0, function() app:hide() end)
    log("toggling " .. app:name())
    return true
end)
clickTap:start()
log("clickTap started; isEnabled=" .. tostring(clickTap:isEnabled()))
log("hs.accessibilityState() = " .. tostring(hs.accessibilityState()))

------------------------------------------------------------------------------
-- Hotkey fallback
------------------------------------------------------------------------------

hs.hotkey.bind({"cmd", "alt"}, "H", function()
    local app = hs.application.frontmostApplication()
    if app then app:hide() end
end)

------------------------------------------------------------------------------
-- Auto-reload on config edit
------------------------------------------------------------------------------

hs.pathwatcher.new(os.getenv("HOME") .. "/.hammerspoon/", function(files)
    for _, file in ipairs(files) do
        if file:sub(-4) == ".lua" then hs.reload(); return end
    end
end):start()

hs.autoLaunch(true)  -- launch Hammerspoon at login

hs.alert.show("Hammerspoon: Dock toggle loaded")
