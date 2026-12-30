-- test22.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
-- ============== 测试1: dlg_table 表格弹窗 ==============
cout(">>> 测试1: dlg_table 表格弹窗")
local headers = {"索引", "名称", "数量", "说明"}
local data = {}
for i = 9, 23 do
    if item[i].valid then
        local it = {
            '第 ' .. i .. ' 格',
            item[i].name,
            item[i].stack,
            item[i].memo
        }
        table.insert(data, it)
    end
end
-- 测试1: 双击某行
local idx = win.dlg_table("背包物品清单(双击选择)", headers, data)
if idx then
    cout("你选了第", idx, "行:", data[idx][1])
else
    cout("关闭了窗口")
end

-- 测试2: 选中行后按回车
local idx = win.dlg_table("背包物品清单(回⻋选择)", headers, data)
if idx then
    cout("你选了:", data[idx][1])
end

-- 测试3: 按ESC或点X关闭
local idx = win.dlg_table("背包物品清单(ESC测试)", headers, data)
if idx then
    cout("选了:", data[idx][1])
else
    cout("按ESC或X关闭, 返回nil")
end
con(item[11])
