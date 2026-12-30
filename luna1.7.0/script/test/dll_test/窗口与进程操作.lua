
-- test11.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
clear()
cout("=== 测试新的窗口和进程 API ===")

local function enum_direct_children(parent_hwnd)
    local list = {}
    local last = 0
    while true do
        local h = win.find_window_ex(parent_hwnd, last, nil, nil)
        if not h or h == 0 then
            break
        end
        table.insert(list, h)
        last = h
    end
    return list
end

local function enum_all_children(parent_hwnd)
    local all = {}
    local function dfs(p)
        local kids = enum_direct_children(p)
        for _, h in ipairs(kids) do
            table.insert(all, h)
            dfs(h)
        end
    end
    dfs(parent_hwnd)
    return all
end

local function find_notepad_edit(hwnd)
    local h = win.find_window_ex(hwnd, 0, "RICHEDIT50W", nil)
    if h and h ~= 0 then
        return h, "RICHEDIT50W"
    end
    h = win.find_window_ex(hwnd, 0, "Edit", nil)
    return h, "Edit"
end

cout("\n[1] 创建记事本进程...")
local pid, proc_handle = win.create_process("notepad.exe")
local hwnd = nil
local edit_hwnd = nil
if pid then
    cout("✅ 进程已创建，PID:", pid)
    local findWinTimeout = 3000
    local start = os.clock() * 1000
    while (os.clock() * 1000 - start) < findWinTimeout do
        hwnd = win.find_window("无标题 - 记事本")
        if hwnd and hwnd ~= 0 then
            break
        end
        win.sleep(100)
    end

    if hwnd then
        cout("\n[2] 查找记事本窗口...")
        cout("✅ 找到窗口，句柄:", hwnd)
        cout("hwnd类型:", type(hwnd), " 值=", hwnd)

        cout("\n[3] 枚举子控件...")
        local children = enum_direct_children(hwnd)
        cout("一级直接子窗口列表：", children)
        local all_children = enum_all_children(hwnd)
        cout("全部递归嵌套子窗口：", all_children)

        edit_hwnd, cls_name = find_notepad_edit(hwnd)
        cout(edit_hwnd, cls_name )
        if edit_hwnd and edit_hwnd ~= 0 then
            cout("\n[4] 找到编辑控件，类名=" .. (cls_name or "unknown"))
            local text = win.get_control_text(edit_hwnd) or ""
            cout("Edit控件当前文本长度:", #text)
            local writeStr = "Hello from Lua!"
            win.set_control_text(edit_hwnd, writeStr)
            cout("✅ 已设置新文本")
            win.send_message(edit_hwnd, 0x00B1, 0, -1)
            local readBack = win.get_control_text(edit_hwnd) or ""
            cout("回读校验：[" .. readBack .. "]")
            if readBack == writeStr then
                cout("✅ 文本写入校验通过")
            else
                cout("❌ 写入校验失败！")
            end
        end

        cout("\n[5] 查找 文本子控件...")
        if edit_hwnd then
            cout("✅ 找到 文本控件，句柄:", edit_hwnd)
        end

        cout("\n[6] 获取 Edit 的父窗口...")
        if edit_hwnd then
            local parent = win.get_parent_window(edit_hwnd)
            if parent == hwnd then
                cout("✅ 父窗口正确")
            else
                cout("❌ 父窗口不匹配")
            end
        end

        cout("\n[7] 测试窗口状态...")
        cout("  窗口是否可见:", win.is_window_visible(hwnd))
        cout("  窗口是否可用:", win.is_window_enabled(hwnd))
    else
        cout("❌ 超时未找到记事本窗口")
    end

    cout("\n[9] 等待记事本关闭（最多等10秒）...")
    cout("请手动关闭记事本窗口...")
    local exit_code, timed_out = win.wait_for_process(proc_handle, 10000)
    if timed_out then
        cout("⏰ 超时，进程仍在运行")
    else
        cout("✅ 进程已退出，退出码:", exit_code or "nil")
    end

    -- ========== 新增：测试发送WM_CLOSE关闭记事本窗口 ==========
    cout("\n[9.1] 发送WM_CLOSE关闭记事本窗口")
    if hwnd and win.is_window_visible(hwnd) then
        win.send_message(hwnd, 0x0010, 0, 0)
        win.sleep(500)
    end
else
    cout("❌ 创建进程失败")
end

cout("\n[10] 获取当前 Lua 进程路径...")
local lua_pid = win.get_pid_by_name("lua54.exe")
if lua_pid then
    local path = win.get_process_path(lua_pid)
    cout("✅ Lua 路径:", path)
end

cout("\n[11] 枚举所有进程（前10个）...")
local procs = win.enum_processes()
local count = math.min(#procs, 10)
for i = 1, count do
    local p = procs[i]
    cout(string.format("  PID:%d | 名称:%s | 线程数:%d",
        p[1], p[5], p[3]))
end
cout("  ... 总计 " .. #procs .. " 个进程")

cout("\n[12] 进程挂起/恢复功能已添加（需要管理员权限）")
cout("  使用方法:")
cout("    win.suspend_process(pid)  -- 冻结进程")
cout("    win.resume_process(pid)   -- 恢复进程")

cout("\n=== 测试完成 ===")
