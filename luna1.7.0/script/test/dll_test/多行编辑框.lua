-- test24.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
-- 多行编辑器
local text = win.dlg_edit("脚本编辑器", "请输入脚本内容:", [[
第一步: 出发
第二步: 战斗
第三步: 返回]])
if text then
    cout("内容:\n" .. text)
else
    cout("取消了")
end
