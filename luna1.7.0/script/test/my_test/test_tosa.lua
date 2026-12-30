clear()
con('---=====测试寻路=====---')

-- con(path.ispass(633, 487))   -- 你天天走的路格  -> 应打 'pass'
-- con(path.ispass(70, 71))     -- 你走不过去的地方 -> 应打 'fail', sG, sO(编号)
-- con(path.find(635, 492))
-- cout(path.find(635, 492))
-- con(isnormal())
function is_goto()
  path.walk(635, 492) --81, 615  635, 492
  con('path.state() = ', path.state())
  repeat
    sleep(100)
    if isbattle() then
      con('进入战斗中...')
      con('path.state() = ', path.state())
      sleep(1000)
    end
  until map.x ==635 and map.y ==492
end

function gen() --生新生成寻路数据
  local i = path.info()
  con(i.floor, i.w, i.h, i.road, i.from, i.cfgcrc)
  con(path.gen())
  local j = path.info()
  con(j.floor, j.road, j.from, j.cfgcrc)
end

function walk_stop() --强制终止寻路
  path.walk(635, 492, nil, nil, function(ok, why) con(ok, why) end)
  sleep(1000)
  path.stop()
end


is_goto()



-- con(path.down(-1))
-- con(path.walk(81, 615))
-- con(path.state())
-- while not isbattle() do
--   sleep(10)
-- end
-- con('已经进入战斗中...')
-- con(path.state())
-- path.stop()
-- con(path.state())
-- local path = path.find(635, 492)
-- con(#path)
-- local n = #path
-- for i = 1, n do
--   con(i, path[i].x, path[i].y)
-- end
-- path.walk(65, 31, nil, nil, function(ok, why) con(ok, why) end)

-- con(path.ispass(70, 67))
-- con(path.ispass(71, 67))

-- for k, v in pairs(unit) do
--   con(v.name,  v.model, v.x, v.y)
-- end

-- local point = 
-- {
--   {537, 614}, {635, 492}, {537, 614}, {81, 615}
--   -- {89, 51}, {106, 91}, {54, 98}, {64, 34}, {69, 121}
-- }
-- repeat
--   for _, p in pairs(point) do
--     local path = path.find(p[1], p[2])
--     for i = 1, #path, 2 do
--       repeat
--         move(path[i].x, path[i].y)
--         sleep(20)
--       until map.x == path[i].x and map.y == path[i].y
--     end
--   end
-- until false