-- SPDX-License-Identifier: GPL-3.0-only
local state = dofile("Mac/switch.lua")
local route = dofile("Mac/route.lua")
local requests, stops = 0, 0
local m = state.new(function() requests=requests+1 end, function() stops=stops+1 end)
m:arm(true,true)
m:sync(true)
assert(requests==0, "startup must be passive")
m:sync(false)
m:retry()
assert(requests==0 and stops==2)
m:sync(true)
m:sync(true)
assert(requests==1, "duplicate USB arrival")
m:retry()
assert(requests==2)
m:suspend()
m:sync(true)
m:resume(true)
m:sync(true)
assert(requests==2, "wake must be passive")
m:arm(false,false)
m:sync(true)
m:retry()
assert(requests==2, "paused retry")

local addr = "00:11:22:33:44:55"
local out, mic
local function device(uid)
    return {
        uid=function() return uid end, name=function() return "Same display name" end,
        setDefaultOutputDevice=function(d) out=d;return true end,
        setDefaultInputDevice=function(d) mic=d;return true end
    }
end
local wrong = device("00-11-22-33-44-00:output")
local speaker = device("00-11-22-33-44-55:output")
local input = device("00-11-22-33-44-55:input")
local outputs = {wrong}
local audio = {
    allInputDevices=function() return {input} end,
    allOutputDevices=function() return outputs end,
    defaultInputDevice=function() return mic end,
    defaultOutputDevice=function() return out end
}
local function yes() return true end
assert(not route.select(audio, addr, yes) and not mic and not out)
outputs={speaker,speaker}
assert(not route.select(audio, addr, yes) and not mic and not out)
outputs={wrong,speaker}
assert(not route.select(audio, addr, function() return false end) and not out)
assert(route.select(audio, addr, yes) and out==speaker and mic==input)

-- Load the actual Hammerspoon controller with deterministic fake devices.
local callbacks, tasks, app, timer, config = {}, {}, {}, {}, {usb="1234:5678",enabled=true}
local marker={vendorID=0x1234,productID=0x5678,eventType="added"}
local connected=false
local function ignore() end
local function watch(cb) return {start=function(self) self.callback=cb; return self end} end
local function schedule(_,f) local t={callback=f,stop=ignore};timer[#timer+1]=t;return t end
local env=setmetatable({
    io={open=function() return {read=function() return addr end,close=ignore} end},
    print=ignore,hs={
        audiodevice=audio,alert={show=ignore},hotkey={bind=function() return {delete=ignore} end},
        settings={get=function(k) return config[k:match("[^.]+$")] end,set=ignore},
        menubar={new=function() return {setTooltip=ignore,setTitle=ignore,setMenu=function(_,f) callbacks.menu=f end} end},
        usb={attachedDevices=function() return connected and {marker} or {} end,watcher={new=watch}},
        caffeinate={watcher={new=watch}},timer={doAfter=schedule,doEvery=schedule,secondsSinceEpoch=function() return 1 end},
        task={new=function(_,cb)
            local t={done=cb,setCallback=function(self,f) self.done=f end,start=function() return true end}
            tasks[#tasks+1]=t;return t
        end}
    }
},{__index=_G})
out,mic,outputs=nil,nil,{}
assert(loadfile("Mac/init.lua","t",env))()
app=env.AirPodsKVM
local function arrive()
    connected=true;app.usb.callback(marker);timer[#timer].callback()
end
local function leave()
    connected=false;app.usb.callback({vendorID=marker.vendorID,productID=marker.productID,eventType="removed"})
end
assert(#tasks==0 and #callbacks.menu()>0)
arrive();leave();tasks[1].done(0)
assert(#tasks==1,"stale verification launched Bluetooth")
arrive();tasks[2].done(0)
app.state:retry()
assert(#tasks==3,"overlapping retry")
leave();tasks[3].done(0)
assert(not out and not mic)
arrive();tasks[4].done(0);tasks[5].done(0)
outputs={speaker};timer[#timer].callback()
assert(out==speaker and mic==input)
print("PASS: Mac startup, USB, pause, wake, retry, cancellation and audio identity")

-- Return while a previous verification or Bluetooth launch is outstanding.
leave();outputs={};out=nil;mic=nil
arrive();leave();arrive();tasks[6].done(0)
assert(#tasks==7, "arrival lost while verifying previous request")
tasks[7].done(0)
leave();arrive();tasks[8].done(0)
assert(#tasks==9, "arrival lost while waiting for open")
leave();arrive();leave();tasks[9].done(0)
assert(#tasks==9, "left again but queued request fired")
arrive();leave();arrive();app.state:suspend();tasks[10].done(0)
assert(#tasks==10,"queued request fired during sleep")
print("PASS: rapid return and cancellation while busy")
