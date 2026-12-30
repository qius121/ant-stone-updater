
-- test12.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
local ts = win.get_ntp_time()
cout("调用完成,返回值类型:"..type(ts))
if ts then
    cout("√ NTP UTC时间戳 = "..ts)
else
    cout("× NTP返回nil，UDP123可能被防火墙拦截")
end
