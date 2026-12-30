-- test19.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
-- 测试1: 两个按钮
local r = win.dlg_buttons("确认", "确定要删除此物品吗？", {"确定", "取消"})
cout("点击了第", r, "个按钮")  -- 确定=1, 取消=2

-- 测试2: 三个按钮
local r = win.dlg_buttons("保存", "文件已修改，是否保存？", {"保存", "不保存", "取消"})
cout("点击了第", r, "个按钮")

-- 测试3: 点X关闭
local r = win.dlg_buttons("退出", "确定退出吗？", {"是", "否"})
cout("结果:", r)  -- nil if closed via X

-- 测试4: 单按钮（通知框）
local r = win.dlg_buttons("提示", "操作已完成！", {"知道了"})
cout("结果:", r)  -- 1
