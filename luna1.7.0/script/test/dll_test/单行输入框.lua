-- test23.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
-- 测试1: 基本输入
local name = win.dlg_input("创建角色", "请输入角色名:")
if name then
    cout("角色名: ", name)
else
    cout("取消了")
end

-- 测试2: 带默认值
local n = win.dlg_input("物品数量", "请输入数量:", "10")
if n then
    cout("数  量: ", n)
else
    cout("取消了")
end

-- 测试3: 空输入点确定
local r = win.dlg_input("备注", "添加备注(可留空):", "")
if r == "" then
    cout("留空了(返回空字符串)")
elseif r then
    cout("备  注: ", r)
else
    cout("取消了")
end
