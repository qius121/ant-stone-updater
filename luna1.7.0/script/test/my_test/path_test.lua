-- path 模块实测: path.info / path.find / path.gen
-- 用法: 进图后在 assa 里运行本脚本, 把控制台输出发回来即可
clear()

local info, err = path.info()
if not info then
    con('path.info FAIL: ', err)
    return
end
con('图 ', info.floor, '  ', info.w, 'x', info.h,
    '  road=', info.road, '  warp=', info.warp,
    '  comps=', tostring(info.comps), '  from=', info.from,
    '  rockex=', info.rockex)

local function tryfind(tag, tx, ty)
    local t = timer()
    local pt, e = path.find(tx, ty)
    if not pt then
        con(tag, ' -> FAIL: ', e)
        return
    end
    local a, b = pt[1], pt[#pt]
    con(tag, ' -> ', #pt, ' 点 / ', t.ms, 'ms / 首(', a.x, ',', a.y,
        ') 尾(', b.x, ',', b.y, ')')
end

local cx, cy = map.x, map.y
con('当前位置: (', cx, ',', cy, ')')

tryfind('原地    ', cx, cy)
tryfind('右5格   ', cx + 5, cy)
tryfind('左上5格 ', cx - 5, cy - 5)
tryfind('图中心  ', info.w // 2, info.h // 2)
tryfind('非法坐标', -1, -1)   -- 应 FAIL: 坐标不在地图范围内

-- 强制重新生成当前图 .luna (配置改过/缓存坏了手动来一发)
local g, ge = path.gen()
if g then
    local info2 = path.info()
    if info2 then con('gen 后 from=', info2.from, ' (刚现算应为 dat)') end
else
    con('path.gen FAIL: ', ge)
end
-- ===== walk / state 实测 (第二期) =====
con('state(初始) = ', path.state())   -- 应 idle

-- 参数校验: 同步失败, 不触发 cb
local _, e1 = path.walk(cx, cy, 17, 60)
con('steplen=17 -> ', e1)             -- 应 步长须1-16
local _, e2 = path.walk(cx, cy, 3, 60001)
con('delay=60001 -> ', e2)            -- 应 步延迟须0-60000毫秒

-- 真走 5 格: 自动节奏/避障/等战斗, 到达后 cb 打印
local ok, e3 = path.walk(cx + 5, cy, 3, 60, 30000, function(w, why)
    con('walk cb: ok=', tostring(w), ' why=', why, ' state=', path.state())
end)
if ok then
    con('walk 启动, state = ', path.state(), ' (walk / 战斗中则 paused)')
    local _, e4 = path.walk(cx, cy, 3, 60)
    con('重复 walk -> ', e4)          -- 应 已有寻路在进行
else
    con('walk 启动失败: ', e3)
end
con('done')
-- walk cb 会在稍后到达时补打一行 (走完自动回 idle)
