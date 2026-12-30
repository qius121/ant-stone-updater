-- 新建脚本（UTF-8 编码，直接写中文就行）
-- ASC 与 Lua 按名变量互通: Lua 简单全局会自动进 ASC 变量表
clear()
lv_num = 123
lv_f = '3.14'
lv_str = 'hello asc'
con(lv_num, lv_f, lv_str)
lv_n1, lv_n2 = 110, 'Tom'


-- con(char.battle, char.name, char.maxhp, char.map, char.fname)
-- con('name='.. char.name, 'maxhp='.. char.maxhp, 'lv='.. char.lv, 'battle='.. char.battle, 'map='.. char.map)
-- if char.battle == -1 then
--   send(14, 'S|4')
-- end
-- path.npc(13, 13, '店长')
-- print('getdaily ->', getdaily(), '...n =', #daily, daily.n)
-- sleep(500)
-- print(daily:state('托马任务'))    -- 已完成（有已完成记录就按已完成）
-- print(daily:state('水田迷宫'))    -- 已完成
-- print(daily:state('成人仪式'))    -- 已完成
-- print(daily:state('6转领宠装'))   -- 进行中（只有进行中）
-- print(daily:state('不存在的任务')) -- nil
-- 1) 背包 item[9..23] 里有没有“牙套”
-- for k, v in pairs(item) do
--     if v.valid then con('item', k, v.name) end
-- end
-- con(pequip(0, '牙套')) 
-- con('A', type(item), item[13] and item[13].name or 'nil')
-- con('B', item[13] and item[13].valid, item[13] and item[13].index)
-- con('C', pequip(0, '合成牙套 2'))
-- con('D', pequip(0, '牙套'))
-- con(puequip(0, '牙套'))             -- 脱宠0的牙套
-- send(127, map.x, map.y, 0, 13, -1)
-- con(game.state)
-- con(GAME(), WORLD())
-- con(dbg.list())
-- con(path.find(4, 18))
-- con(path.ispass(13, 19))
-- while char.point > 0 do
--     send(64, 3)
--     sleep(50)
-- end
-- path.map(1000, 92, 99)
-- path.down(200)
-- sobmp()
-- send(34, 2)
-- con(skill)
-- local p = require('pet')
-- local utils = require('utils')
-- con(p[1].state)
-- for k, v in pairs(unit) do
--     if v.mapid == map.id then
--         con(v.name)
--     end
-- end
-- con(unit[1])
-- for k, v in pairs(skill) do
--     if type(v) == 'table' then
--         con(k, v.name, v.memo)
--     end
-- end
-- path.map(3000)
-- path.stop()
-- con(path.ispass(378, 308))--可通行
-- con(path.ispass(377, 308))--可通行
-- con(path.ispass(376, 308))--可通行
-- con(path.ispass(419, 358))--可通行
-- con(path.ispass(420, 358))--可通行
-- con(path.ispass(421, 358))--可通行
-- con(path.ispass(422, 358))--不可通行
-- con(path.ispass(423, 358))--不可通行
-- con(path.ispass(424, 358))--可通行
-- con(path.ispass(425, 358))--可通行
-- con(path.ispass(426, 358))--可通行
-- con(path.ispass(427, 358))--可通行
-- con(path.ispass(428, 358))--可通行
-- con(path.ispass(429, 358))--可通行
-- con(path.ispass(430, 358))

-- path.walk(67, 95)
-- path.walk(19, 20)
-- path.walk(59, 92)
-- con('寻路完成')