
-- test10.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
win = require("win")
package.loaded['mod.utils'] = nil
local utils = require('mod.utils')  -- ✅ 真正重新加载了！
local t = timer()
cls()
clear()
con('win内置时间延迟函数win.sleep精度测试')
local n = 0
for i = 1, 10 do
    win.sleep(1000)
    n = n + 1
end
con('平均每次延迟用时: ' .. t.sec / n)
con('luna内置时间延迟函数sleep精度测试')
t = timer()
n = 0
for i = 1, 10 do
    sleep(1000)
    n = n + 1
end
con('平均每次延迟用时: ' .. t.sec / n)