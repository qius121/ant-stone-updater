
-- path.walk(74, 34, 5, 30)
local t = timer()
-- path.down(-1, function(ok, msg)
--     con('寻路数据完成, 用时: ' .. t.sec..'秒', ok, msg)
-- end)
-- (297,25) 本图是异岛 -> walk 自动: BFS找中转传点 -> 走到 -> 踩点换图 -> 新图续走
path.walk(65, 31, 3, 60, function(ok, why)
    con('>>> walk 结束:', ok, why, '图=', map.id, '坐标=', map.x .. ',' .. map.y)
end)

-- 主流程自由打印状态(walk 后台跑, 不占脚本)
while path.state() ~= 'idle' do
    con('状态:', path.state(), '图=', map.id, '坐标=', map.x .. ',' .. map.y)
    sleep(1000)
end
con('已终态')