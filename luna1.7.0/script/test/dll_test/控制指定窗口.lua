

---@diagnostic disable: redundant-parameter
-- test08.lua
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local function shake_window(hwnd, offset, times)
    offset = offset or 6
    times = times or 10
    local l, t, r, b = win.get_window_rect(hwnd)
    if not l then return end
    local w = r - l
    local h = b - t
    for i = 1, times do
        win.set_window_pos(hwnd, l + offset, t, w, h)
        win.sleep(20)
        win.set_window_pos(hwnd, l - offset, t, w, h)
        win.sleep(20)
    end
    win.set_window_pos(hwnd, l, t, w, h)
end

local VK_F6 = 117
local VK_F7 = 118
local VK_F8 = 119
local VK_F12 = 123
local last5, last6, last7 = false, false, false

con("F6 窗口闪烁 | F7 半透明化 | F8 窗口抖动 | F12 程序退出")
while true do
    local f6 = win.get_async_key_state(VK_F6)
    local f7 = win.get_async_key_state(VK_F7)
    local f8 = win.get_async_key_state(VK_F8)
    local f12 = win.get_async_key_state(VK_F12)
    local hwnd = win.get_foreground_hwnd()

    if f6 and not last6 then
        con("F6 闪烁窗口")
        win.flash_window_ex(hwnd, 10, 150)
    end

    if f7 and not last6 then
        con("F7 半透明化")
        for i = 1, 5 do
            win.set_window_alpha(hwnd, 130)
            win.sleep(50)
            win.set_window_alpha(hwnd, 255)
            win.sleep(50)
        end
    end

    if f8 and not last7 then
        con("F8 窗口抖动")
        shake_window(hwnd)
    end

    if f12 and not last12 then
        con("F12 退出程序")
        break
    end
    last6, last7, last8, last12 = f6, f7, f8, f12
    win.sleep(30)
end
