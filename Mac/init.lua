-- SPDX-License-Identifier: GPL-3.0-only
-- Passive on startup. Follow reacts to a new marker, never to a missing one.
local root = debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or "."
local state = dofile(root .. "/switch.lua")
local route = dofile(root .. "/route.lua")
local runtime = os.getenv("HOME") .. "/Library/Application Support/AirPodsKVM/"
local file = io.open(runtime .. ".airpods-address", "r")
local address = file and file:read("*l")
if file then file:close() end
if not address or not address:match("^%x%x:%x%x:%x%x:%x%x:%x%x:%x%x$") then
    hs.alert.show("AirPods KVM: run Identify.command and restart")
    return
end

local prefix = "local.airpodsKVM."
local marker = hs.settings.get(prefix .. "usb")
local menu = assert(hs.menubar.new())
local audio = hs.audiodevice
local controller, hotkey, operation, launcher
local timers = {}
local label = "Ready"
local function status(message, alert)
    label = message
    menu:setTooltip("AirPods KVM — " .. message)
    print(os.date("%H:%M:%S") .. " KVM " .. message)
    if alert then hs.alert.show("AirPods • " .. message, 2) end
end

local function clearTimer(key)
    if timers[key] then timers[key]:stop(); timers[key] = nil end
end

local function later(key, seconds, callback)
    clearTimer(key)
    timers[key] = hs.timer.doAfter(seconds, function()
        timers[key] = nil
        callback()
    end)
end

local function identifier(device)
    if device.vendorID and device.productID then
        return string.format("%04X:%04X", device.vendorID, device.productID)
    end
end

local function present(id)
    if not id then return false end
    local count = 0
    for _, device in ipairs(hs.usb.attachedDevices() or {}) do
        if identifier(device) == id then count = count + 1 end
    end
    return count == 1
end

-- Never terminate the open process and assume its Bluetooth child stopped.
-- Block overlap until open -W reports the application has exited.
local pending = false
local function cancel()
    pending = false
    operation = nil
    clearTimer("route")
    clearTimer("arrival")
end

local function connect(manual)
    if operation then return end
    if launcher then
        -- An earlier USB removal invalidated the old request. Coalesce new
        -- arrivals until the old launcher exits, then check the marker again.
        if not manual then pending = true end
        status("Waiting for previous request", manual)
        return
    end
    local token = {}
    operation = token
    local function valid()
        return operation == token and not controller.asleep and
            (manual or (controller.enabled and controller.present and present(marker)))
    end
    if not valid() then cancel(); return end
    status("Requesting audio")
    local deadline = hs.timer.secondsSinceEpoch() + 10
    local output, input = route.pair(audio, address)
    if not (output and input) then
        local job
        local function release()
            if launcher ~= job then return false end
            launcher = nil
            if pending then
                pending = false
                connect(false)
                return false
            end
            return operation == token
        end
        local function done(code)
            if not release() then return end
            if operation == token and code ~= 0 then
                cancel()
                status("Cannot launch Pods Connect. Check installation", true)
            end
        end
        -- Build.command verifies the installed bundle and blueutil before launch.
        job = hs.task.new("/bin/zsh", done, {"-f", root .. "/Build.command", "verify"})
        if not job then cancel(); status("Cannot start verification", true); return end
        launcher = job
        job:setCallback(function(code)
            if not release() then return end
            if not valid() then cancel(); return end
            if code ~= 0 then cancel(); status("Run Install Tools.command again", true); return end
            job = hs.task.new("/usr/bin/open", done, {
                "-g", "-W", runtime .. "Pods Connect.app", "--args", "--connect", address
            })
            launcher = job
            if not job or not job:start() then done(1) end
        end)
        if not job:start() then done(1); return end
    end
    timers.route = hs.timer.doEvery(0.25, function()
        if not valid() then cancel(); return end
        if route.select(audio, address, valid) then
            cancel()
            status("Input and output ready", manual)
        elseif hs.timer.secondsSinceEpoch() >= deadline then
            cancel()
            status("No audio route. Check Bluetooth permission and retry", true)
        end
    end)
end

controller = state.new(function() connect(false) end, cancel)
local function draw()
    local mode = timers.learn and "Learn" or not controller.enabled and "Test"
        or controller.present and "Follow" or "Hold"
    menu:setTitle("Pods · " .. mode)
end

local function retry()
    if present(marker) then controller:retry() end
end

local function enable(on)
    clearTimer("learn")
    clearTimer("confirm")
    if hotkey then hotkey:delete(); hotkey = nil end
    controller:arm(on and marker ~= nil, present(marker))
    if controller.enabled then
        hotkey = hs.hotkey.bind({"ctrl","alt","shift"}, "f11", retry)
        if not hotkey then status("Shortcut unavailable. Use menu Retry", true) end
    end
    hs.settings.set(prefix .. "enabled", controller.enabled)
    draw()
end

local function learn()
    enable(false)
    later("learn", 20, function() draw(); status("Learning timed out", true) end)
    draw()
    status("Connect only your USB marker within 20 seconds", true)
end

local usb = hs.usb.watcher.new(function(device)
    local id = identifier(device)
    if not id then return end
    if timers.learn and device.eventType == "added" then
        clearTimer("learn")
        draw()
        later("confirm", 0.4, function()
            if not present(id) then status("Device not unique. Learn again", true); return end
            local answer = hs.dialog.blockAlert("Use this USB device?",
                (device.productName or "USB") .. "  " .. id, "Use device", "Cancel")
            if answer == "Use device" and present(id) then
                marker = id
                hs.settings.set(prefix .. "usb", id)
                enable(false)
                status("Learned. Choose Enable Follow", true)
            end
        end)
    elseif id == marker then
        if device.eventType == "removed" then
            cancel()
            controller:sync(false)
            draw()
        elseif device.eventType == "added" then
            later("arrival", 0.4, function() controller:sync(present(marker)); draw() end)
        end
    end
end):start()

local cw = hs.caffeinate.watcher
local wake = cw.new(function(event)
    if event == cw.systemWillSleep or event == cw.screensDidLock or event == cw.sessionDidResignActive then
        clearTimer("wake")
        controller:suspend()
        draw()
    elseif event == cw.systemDidWake or event == cw.screensDidUnlock or event == cw.sessionDidBecomeActive then
        controller:suspend()
        draw()
        later("wake", 3, function() controller:resume(present(marker)); draw() end)
    end
end):start()

local function reset()
    enable(false)
    marker = nil
    hs.settings.clear(prefix .. "usb")
    hs.settings.clear(prefix .. "enabled")
    status("USB settings cleared", true)
end

menu:setMenu(function()
    local out, mic = audio.defaultOutputDevice(), audio.defaultInputDevice()
    return {
        {title="AirPods KVM • " .. label, disabled=true},
        {title="Output   " .. (out and out:name() or "—"), disabled=true},
        {title="Input   " .. (mic and mic:name() or "—"), disabled=true},
        {title="USB   " .. (marker or "not learned"), disabled=true},
        {title="-"},
        {title="Test connection now", disabled=controller.enabled, fn=function() connect(true) end},
        {title="Learn USB device…", fn=learn},
        {title=controller.enabled and "Pause automation" or "Enable Follow",
            disabled=not marker or timers.learn ~= nil, fn=function() enable(not controller.enabled) end},
        {title="Retry", disabled=not controller.enabled or not controller.present, fn=retry},
        {title="Reset settings", fn=reset}
    }
end)
status(route.ready(audio, address) and "Input and output ready" or "Waiting for test")
enable(hs.settings.get(prefix .. "enabled") == true)
AirPodsKVM = {usb=usb, wake=wake, menu=menu, state=controller}
