-- SPDX-License-Identifier: GPL-3.0-only
-- AirPods publish separate Core Audio UIDs derived from the Bluetooth address.
local R = {}
function R.matches(device, address, direction)
    if not device or not address then return false end
    local uid = (device:uid() or ""):upper():gsub("-", ":")
    return uid == address:upper() .. ":" .. direction:upper()
end

local function unique(devices, address, direction)
    local found
    for _, device in ipairs(devices) do
        if R.matches(device, address, direction) then
            if found then return nil end
            found = device
        end
    end
    return found
end

function R.pair(audio, address)
    return unique(audio.allOutputDevices(), address, "output"),
           unique(audio.allInputDevices(), address, "input")
end

function R.ready(audio, address)
    return R.matches(audio.defaultOutputDevice(), address, "output")
       and R.matches(audio.defaultInputDevice(), address, "input")
end

function R.select(audio, address, valid)
    local out, mic = R.pair(audio, address)
    if not out or not mic or not valid() then return false end
    if not R.matches(audio.defaultOutputDevice(), address, "output") then
        if not out:setDefaultOutputDevice() then return false end
    end
    if not valid() then return false end
    if not R.matches(audio.defaultInputDevice(), address, "input") then
        if not mic:setDefaultInputDevice() then return false end
    end
    return R.ready(audio, address)
end
return R
