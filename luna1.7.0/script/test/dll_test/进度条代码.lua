
-- 新建脚本1.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
local function smooth_bar(cur,total,w)
    local p=cur/total
    local full=math.floor(p*w)
    local rem=w-full
    local b=string.rep("█",full) .. 
    		string.rep("▓",rem//5) .. 
    		string.rep(">",rem-rem//2)
    return "\r["..b.."] "..math.floor(p*100).."%"
end

local total=20
for i=1,total do
    con(smooth_bar(i,total,20))
    sleep(50)
    clear()
end

local function progress_bar(cur, total, w)
    w = w or 25
    local p = cur / total
    local b = string.rep("█", math.floor(p * w)) ..
        		string.rep(">", w - math.floor(p * w))
    return "\r[" .. b .. "] " .. math.floor(p * 100) .. "%"
end
-- 模拟循环 ░ ▒ ▓ 
local total = 20
for i = 1, total do
    cout(progress_bar(i, total, 20))
    sleep(100)
    cls()
end

cout("完成！") 
