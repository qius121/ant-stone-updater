-- test16.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win") -- 导入win.dll模块
cls()
local path = 'E:/game/sa/tools/luna/'
local arr =
{
    { 1, '根目录', '' },
    { 2, 'Script脚本目录', 'script' }, -- sunas脚本路径
    { 3, 'lib目录', 'lib' },
    { 4, 'luna_api手册', 'docs/Luna_API.md' },
    { 5, 'win.dll_api手册', 'docs/win.dll.md' },
}
-- win.open(script) -- 打开 exe
local headers = { "索引", "说明" }
local idx = win.dlg_table('常用快捷方式[***双击即可打开***]', headers, arr, { 120, 500 }) -- 显示随身仓物品清单列表
if idx then
	cout("你选择了第 " .. idx .. " 个快捷方式: " .. arr[idx][2])
	local path_str = path + arr[idx][3]
	win.open(path_str) -- 打开目标
else
	cout('你并没有选择任意一项')
end
