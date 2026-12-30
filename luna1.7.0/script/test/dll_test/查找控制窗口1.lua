
---@diagnostic disable: redundant-parameter, cast-local-type
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
-- =========配置区==========
local target_hwnd = 0   -- 填目标窗口句柄，例如 0x00123456
local target_pid = 0
local hotkey_code = 123 -- F1键 VK_F1=112；F2=113，ESC=27，回车=13
local hide_flag = false
local EXE_NAME = 'sa_8001.exe'
-- =========================
local function get_hwnd_by_pid(target_pid)
    local result = {}
    local window_list = win.enum_all_windows(false, true, true)
    for _, w in ipairs(window_list) do
        -- cls()
        local pid = win.get_window_pid(w[1])
        if target_pid == pid then
            -- cout(w[1])
            return w[1]
        end
    end
    return nil
end
target_pid = win.get_pid_by_name(EXE_NAME)
if not target_pid then
    con('未找到目标进程')
    -- error(string.format("未找到进程: %s", EXE_NAME))
else
    cout(string.format("✓ PID = %d", target_pid))
    -- 示例：通过类名找窗口，把这里改成你的窗口类名
    -- target_hwnd = find_hwnd_by_class("StoneCat")

    if target_hwnd == 0 then
        cout("查找目标窗口句柄！")
        target_hwnd = get_hwnd_by_pid(target_pid)
    end
    cout('目标窗口句柄: ' .. target_hwnd)
    -- 隐藏窗口
    win.show_window(target_hwnd, 0) -- SW_HIDE=0 完全隐藏
    hide_flag = true
    cout("窗口已隐藏，按下F12恢复窗口")
    win.msgbox('脱机窗口已经隐藏,按下F12恢复', '<提示>', 0)
    -- 循环等待热键
    while hide_flag do
        -- 检测按键是否按下
        local pressed = win.get_async_key_state(hotkey_code)
        if pressed then
            -- 恢复显示窗口
            win.show_window(target_hwnd, 1) -- SW_SHOWNORMAL=1显示
            hide_flag = false
            cout("检测到热键F12，窗口恢复显示")
            break
        end
        sleep(50)
    end
    -- sleep(100)
    -- win.set_window_pos(target_hwnd, 0, 0, 1600, 1024)
    -- test05.lua
end