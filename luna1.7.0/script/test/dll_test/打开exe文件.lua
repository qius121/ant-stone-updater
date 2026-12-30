
-- test15.lua
package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
-- 生成 lib 目录的绝对路径，放到 lib 目录下去执行
local lib_dir = "E:\\game\\sa\\tools\\StoneSun\\lib"
local exe_path = lib_dir .. "\\Lock_ws.exe"

local pid, handle = win.create_process(
    "\"" .. exe_path .. "\"",   -- 命令行
    lib_dir,                     -- 工作目录 = exe 所在目录
    0                            -- 正常窗口
)

if handle then
    cout("进程启动成功! PID: " .. pid)
    win.sleep(3000)              -- 等3秒
    win.kill_process(pid)        -- 杀掉进程
    win.close_handle(handle)
    cout("进程已关闭")
else
    cout("启动失败: " .. pid)
end
