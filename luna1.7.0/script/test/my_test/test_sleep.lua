package.cpath = package.cpath .. ";lib/?.dll"
local win = require("win")
cls()
local t = timer()
con("hello")
con("A) con 单次 =", t.ms, "ms")

t = timer()
con(char.x, char.y, char.dir, 'x, y, dir 用时：', t.ms )

t = timer()
con(map.x, map.y, map.id, map.name, 'x, y, id, name 用时：', t.ms)

t = timer()
sleep(1000)
con('sleep1000 用时：', t.ms)

t = timer()
win.sleep(1000)
con('win.sleep1000 用时：', t.ms)