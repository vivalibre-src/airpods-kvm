-- A positive edge permits one request. Absence never releases Bluetooth.
local M={}
function M.new(request,cancel)
 local m={present=false,enabled=false,asleep=false}
 function m:arm(on,now)
  cancel();self.enabled=not not on;self.present=now
 end
 function m:sync(now)
  if self.asleep or now==self.present then return end
  self.present=now
  if not now then cancel() elseif self.enabled then request() end
 end
 function m:retry()
  if self.enabled and self.present and not self.asleep then request() end
 end
 function m:suspend() cancel();self.asleep=true;self.present=false end
 function m:resume(now) self.asleep=false;self.present=now end
 return m
end
return M
