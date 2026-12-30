-- test21.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local data = {}
for i= 9, 23 do
	if item[i].valid then
		local item = i .. ' 名称: ' .. item[i].name .. ' 数量: ' .. item[i].stack
		table.insert(data,item)
	end
end
local r = win.dlg_buttons("背包物品列表", "请选择物品", data, 3, 200)
if r then
	cout("点击了第", r, "个按钮")
	cout('选择背包物品: '..'索引: '..data[r])
else
	cout('你并没有选择任何项')
end
