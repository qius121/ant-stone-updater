-- so循环打码测试
-- btn('#fgfg')
close()
clear()
local win = require("win")
local utils = require("utils")
if map.id != 2005 then win.msgbox('请到渔村医院','地图错误') exit() end
if map.x != 21 or map.y != 6 then path.walk(21, 6) end
repeat
    sleep(100)
until map.x == 21 and map.y == 6
send(34, 2)
sleep(500)
local n, wrong = 0, 0
repeat
    -- cls()
    sleep(100)
    repeat
        send(34, 2)
        sleep(500)
    until isdlg()
    btn(1)
    sleep(500)
    repeat
        local t = sobmp()
        if t ~= '' then
            btn('#' .. t)
        end
        sleep(500)
    until !isdlg()
    if utils:contains(chat[1], '有误') then wrong = wrong + 1 end
    n = n + 1
    con('总打码次数: ' .. n .. ' ,错误次数: ' .. wrong)
    local pp = string.format('%.2f', (1-wrong / n) * 100)
    con('正确率: ' .. pp .. '%')
    sleep(500)
until false




-- package.loaded["utils"] = nil
-- package.loaded["its"] = nil
-- require('utils')
-- local its = require('item')
-- local win = require("win")
-- local s = win.str:init('12345,上山打老虎,体重350,体长3米5')
-- utils:buy('米1')
-- con(s.self)

-- con(path.find(666, 235))
-- goto_npc('少女')
-- path.npc(90, 90, '研究')
-- con(dialog.data)
-- btn(5)

-- send(81, 1)
-- repeat
--     sleep(100)
-- until map.id == 2000
-- path.map(40)
-- set('自动逃跑', 1)
-- local flag = 0
-- repeat

--     if flag == 0 and map.y < 300 and map.y > 290 then
--         set('自动逃跑', 0)
--         flag = 1
--     end
--     if flag == 1 and isdlg() then
--         btn('确定')
--     end
--     if flag == 1 and map.y < 290 then
--         set('自动逃跑', 1)
--         flag = 2
--     end
--     sleep(100)
-- until map.id == 40
-- con('到达海底通路')


-- path.stop()
-- set('锁定时间', 4)
-- for k, v in pairs(unit) do
--     if v.name == '猛犸快递' then
--         con(k, v.name, v.mapid, v.x, v.y)
--     end
-- end
-- path.walk(103, 80)
-- repeat
--     sleep(10)
-- until map.x == 103 and map.y == 80
-- send(3, 6, 0, 103, 80, -1)
-- sleep(1000)
--     repeat
--         send(3, 3, 0, map.x, map.y, -1)
--         sleep(10)
--     until map.id == 2000
-- sleep(50)
-- send(67, 15, 21, 242, 263, 0, '3\\z15')
-- send(3, 3, 0, 103, 80, -1)

-- send(67, char.x, char.y, 1000, 3139, 4, '')
-- send(67, char.x, char.y, 1000, 3139, 4, '')
-- sleep(100)
-- send(67, char.x, char.y, 1000, 3143, 4, '')
-- sleep(20)
-- send(3, 6, 0, map.x, map.y, -1)

-- sleep(100)
-- send(67, char.x, char.y, 242, 263, 0, '2\\z15')
-- send(3, 3, 71, map.x, map.y, -1)
-- path.stop()
-- local t = timer()
-- local map_id = 1002
-- path.map(map_id, 15, 16)
-- repeat
--   sleep(100)
-- until map.id == map_id
-- con('寻路到萨村用时: ' .. t.ms)





