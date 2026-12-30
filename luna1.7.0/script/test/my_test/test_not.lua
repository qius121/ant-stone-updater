package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")

sleep(20)
local a, b = 1, 2
if a != b and !(a == b) then con('bang OK') end
local str0, str1 = '你好', nil
if str0 then print(str0) end
if !str1 then print(tostring(str1)) end
