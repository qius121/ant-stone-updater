
-- test04.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local t1 = win.perf_counter()
win.sleep(200)
local t2 = win.perf_counter()
cout("精准延时200毫秒:",string.format("%.5f", t2-t1))
local ntp = win.get_ntp_time()
con('当前系统时间: ' .. os.date("%Y-%m-%d %H:%M:%S"))
if not ntp then
    cout("网络时间获取失败")
else
    local sec = math.floor(ntp)
    local ms = math.floor((ntp - sec)*1000)
    local utc = os.date("!*t", sec)
    utc.hour = utc.hour + 8
    if utc.hour >= 24 then
        utc.hour = utc.hour - 24
        utc.day = utc.day + 1
    end
    local str = string.format("%04d-%02d-%02d %02d:%02d:%02d",
        utc.year,utc.month,utc.day,utc.hour,utc.min,utc.sec,ms)
    con('当前网络时间: ' .. str)
end


--打开记事本
-- win.shellexecute(nil,"notepad.exe",nil,nil,1)
