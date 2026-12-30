
---@diagnostic disable: undefined-global, deprecated, missing-parameter, redundant-parameter
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win") -- 根目录下的win.dll
local str = win.	str
cls()
clear()
cout('asda' * 2 + 123)
local s = str:init('12345,上山打老虎') -- 初始化字符串对象
cout(s.self) -- 输出字符串对象
cout(s.split(',')) -- 输出字符串对象的split方法
cout(s[7]) -- 输出字符串对象的第7个字符
cout('a' * 5) -- 输出字符乘法结果 输出aaaaaaaa
local exe_name = "SunasClientClass"
-- 查找StoneCat窗口
local function find_stonecat()
    local h = win.get_top_hwnd()
    local MAX = 256
    local cnt = 0
    while h ~= 0 and cnt < MAX do
        local cls = win.get_class_name(h)
        if cls == exe_name then
            return h
        end
        h = win.get_next_hwnd(h)
        cnt = cnt + 1
    end
    return nil
end

local hwnd = find_stonecat()
if not hwnd then
    print("未找到Sunas窗口，退出")
else
    local s = "Sunas句柄：" .. hwnd
    win.msgbox(s, "发现可见Sunas窗口", 0)
    win.min_window(hwnd)
    win.msgbox('3秒后恢复Sunas窗口', "恢复窗口", 0)
    for i = 1, 3 do
        cout("循环第 " .. i .. " | 3")
        sleep(1000)
    end
    win.restore_window(hwnd)
    cout("循环全部完成，Sunas窗口已还原")
end
win.msgbox('2秒后Sunas窗缩放到1600*1024', "缩放窗口", 0)
sleep(2000)
if hwnd then
	win.set_window_pos(hwnd, 0, 0, 1600, 1024)
end
