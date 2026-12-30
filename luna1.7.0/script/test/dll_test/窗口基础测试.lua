
---@diagnostic disable: redundant-parameter
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
function win.enumwindow(filterVisible, skip_taskbar, skip_uwp)
    filterVisible = filterVisible or false
    skip_taskbar = skip_taskbar ~= false
    skip_uwp = skip_uwp ~= false
    local skipClasses = {
        ["Shell_TrayWnd"] = true,
        ["Windows.UI.Core.CoreWindow"] = true,
        ["ApplicationFrameWindow"] = true,
        ["WTWindow"] = true,
    }
    local ret = {}
    local h = win.get_top_hwnd()
    local MAX = 256
    local cnt = 0
    while h and h ~= 0 and cnt < MAX do
        local ok = true
        if filterVisible then
            ok = win.is_window_visible(h)
        end
        local cls, title
        -- 防御：hwnd有效才调用接口
        if h ~= 0 then
            cls = win.get_class_name(h)
            title = win.get_window_title(h)
        end
        local skip = false
        if skip_taskbar and skipClasses[cls] then
            skip = true
        end
        if skip_uwp then
            if cls == "Windows.UI.Core.CoreWindow" or cls == "ApplicationFrameWindow" or cls == "WTWindow" then
                skip = true
            end
        end
        if ok and not skip then
            table.insert(ret, {
                hwnd = h,
                title = title,
                class = cls
            })
        end
        -- 更新下一个句柄
        h = win.get_next_hwnd(h)
        cnt = cnt + 1
    end
    return ret
end

cout("==========1.窗口枚举测试==========")
local list = win.enumwindow(true, true, true)
cout("应用窗口数量：", #list)
for i, v in ipairs(list) do
    cout(i, string.format("%d", v.hwnd), v.title, v.class)
end
-- 拿到StoneCat窗口
local sc_hwnd = nil
for _, v in ipairs(list) do
    if v.class == "StoneCat" then
        sc_hwnd = v.hwnd
        break
    end
end
if not sc_hwnd then
    cout("未找到StoneCat窗口，终止后面窗口相关测试")
    return
end
cout("\nStoneCat hwnd = " .. sc_hwnd)
cout("\n==========2.get_window_pid 获取进程PID==========")
local pid = win.get_window_pid(sc_hwnd)
cout("StoneCat PID = " .. pid)
cout("\n==========3.get_window_rect 窗口坐标==========")
local l, t, r, b = win.get_window_rect(sc_hwnd)
cout(string.format("left=%d top=%d right=%d bottom=%d 宽=%d 高=%d", l, t, r, b, r - l, b - t))
cout("\n==========4.get_window_title 读取窗口标题==========")
local curTitle = win.get_window_title(sc_hwnd)
cout("当前标题：" .. curTitle)
cout("\n==========5.is_window_visible 窗口可见性==========")
local vis = win.is_window_visible(sc_hwnd)
cout("窗口可见：" .. tostring(vis))
cout("\n==========6.get_cursor_pos 获取鼠标坐标==========")
local mx, my = win.get_cursor_pos()
cout(string.format("鼠标当前 x=%d y=%d", mx, my))
cout("\n==========7.剪贴板读写测试==========")
--写剪贴板
local okSetClip = win.set_clipboard("测试文本123 abc 中文")
cout("写入剪贴板结果：" .. tostring(okSetClip))
--读剪贴板
local clipText = win.get_clipboard()
cout("读取剪贴板内容：[" .. tostring(clipText) .. "]")
cout("\n==========8.msgbox弹窗测试==========")
win.msgbox("这是msgbox测试弹窗", "提示", 0)
--==================== 下面是会改变窗口状态的，需要测试把--去掉 ====================
cout("\n----- set_window_pos 移动窗口测试(250,250,800,600) -----")
win.set_window_pos(sc_hwnd, 10, 10, 1600, 1024)
cout("\n----- set_top_most 置顶 -----")
win.set_top_most(sc_hwnd, true)
sleep(1000)
win.set_top_most(sc_hwnd, false)
cout("\n----- min_window最小化 + restore_window还原 -----")
win.min_window(sc_hwnd)
sleep(1000)
win.restore_window(sc_hwnd)
cout("\n----- max_window最大化 + restore_window还原 -----")
win.max_window(sc_hwnd)
sleep(1000)
win.restore_window(sc_hwnd)
cout("\n----- set_window_title 修改标题，测试完改回去 -----")
win.set_window_title(sc_hwnd, "【测试修改标题】")
sleep(1000)
win.set_window_title(sc_hwnd, curTitle)
cout("\n----- set_cursor_pos 设置鼠标位置 -----")
win.set_cursor_pos(400, 300)
-- print("\n----- keybd简单按键(回车键) -----")
-- win.keybd(13)
sleep(1000)
cout("\n----- close_window关闭窗口（谨慎！会关掉StoneCat） -----")
-- win.close_window(sc_hwnd)
cout("\n=====全部只读接口测试完成，修改类接口请手动打开注释测试=====")
