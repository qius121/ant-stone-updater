
-- 新建脚本.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
-- ===== 测试1: dlg_open（仅显示 txt 和 lua 文件）=====
local path = win.dlg_open("选择文本或Lua文件")
if path then
    cout("选中文件:", path)
    -- 自己读内容
    local f = io.open(path, "r")
    if f then
        cout("内容:\n" .. f:read("*a"))
        f:close()
    end
else
    cout("取消了")
end

-- ===== 测试2: dlg_save（选路径 + 自动写入）=====
local content = [[这是自动保存的测试内容
第一行: hello
第二行: world]]
local saved = win.dlg_save("保存测试文件", content, "txt")
if saved then
    cout("已保存到:", saved)
else
    cout("取消或失败")
end
