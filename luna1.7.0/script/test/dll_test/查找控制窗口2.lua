

---@diagnostic disable: missing-parameter, redundant-parameter
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
--查找StoneCat窗口
local function find_stonecat()
    local h = win.get_top_hwnd()
    local MAX = 256
    local cnt = 0
    while h ~= 0 and cnt < MAX do
        local cls = win.get_class_name(h)
        if cls == "StoneCat" then
            return h
        end
        h = win.get_next_hwnd(h)
        cnt = cnt + 1
    end
    return nil
end

local hwnd = find_stonecat()
if not hwnd then
    print("未找到StoneCat窗口，退出")
else
    local s = "StoneCat句柄：" .. hwnd
    win.msgbox(s, "发现可见cat窗口", 0)
    win.min_window(hwnd)
    win.msgbox('5秒后恢复cat窗', "恢复窗口", 0)
    for i = 1, 3 do
        print("循环第 " .. i .. " / 3")
        sleep(1000)
    end
    win.restore_window(hwnd)
    print("循环全部完成，cat窗口已还原")
end
