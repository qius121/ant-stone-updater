
---@diagnostic disable: undefined-global, deprecated, lowercase-global, missing-parameter, need-check-nil, redundant-parameter
-- package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local t = timer()
-- win是其它模块dll或lua标准模块
local str = win.str
local utils = win.utils
local ret = win.msgbox("DLL调用是否成功?", "提示", 0)
cout(ret)
cout('sd' + 'asd' + '65' * 3)
local s = str:init('12345,上山打老虎')
cout(s.self)
sleep(500)
cout(s.split(','))
cout(s[7])
cout('a' * 5)
cout('播放音乐')
win.play_audio("media/new_msg.mp3")
sleep(3000)
cout('脚本用时:' + t.sec)
win.stop_audio()
win.unload()
package.loaded.win = nil
_G.win = nil
