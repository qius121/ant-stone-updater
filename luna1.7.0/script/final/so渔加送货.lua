---@diagnostic disable: undefined-global, lowercase-global, different-requires
-- ============================================================================
--  渔村 ⇄ 加儿 送货脚本 (luna 版)
--  仅依赖 luna 核心 API, 无需 require 任何 mod(避免全局 item 表冲突)
--  核心用到: char / unit / item / path / send / timer / cout / log.*
-- ============================================================================

-- ---------- 自造 helper(核心没有的能力, 用函数补齐) ----------

-- 同步走路到 (x, y), 跨图交给 path.walk; 返回是否到达
local function walk_to(x, y)
    repeat
        path.walk(x, y)
        for i = 1, 100 do
            sleep(10)
            -- con(map.x, map.y, path.state())
            if char.x == x and char.y == y and path.state() == 'idle' then
                return true
            end
        end
        return false
    until false
end

-- 按名字模糊找 NPC(带超时重试), 返回 id; 找不到返回 nil
local function find_npc(key, id)
    local info = npcInfo[key]
    if info.id > 0 then return info.id end
    for k, v in pairs(unit) do
        -- con(k, v.name, info.name)
        if type(v) == 'table' then
            -- con(k, v.name, info.name, v.mapid, id)
            if v.name == info.name and v.mapid == id then
                -- con(k, v.name, v.mapid)
                npcInfo[key].id = k
                return k
            end
        end
    end
    log.warn('找不到NPC: ', info.name)
    return nil
end

-- 统计背包(9-23)名字含 name 的堆叠总数
local function count_item(name)
    local n = 0
    for i = 9, 23 do
        local t = item[i]
        if t and t.valid and t.name and t.name:find(name, 1, true) then
            n = n + (t.stack or 1)
        end
    end
    return n
end

-- 丢弃名字含 name 的物品, 最多 want 个(逐个丢, 兼容堆叠)
local function drop_item(name, want)
    want = want or 1
    for i = 9, 23 do
        local t = item[i]
        if t and t.valid and t.name and t.name:find(name, 1, true) then
            local times = math.min(want, t.stack or 1)
            for _ = 1, times do
                send(19, char.x, char.y, i) -- 19 = DI 丢物品
                sleep(10)
            end
            return true
        end
    end
    return false
end

-- ---------- 脚本主体(沿用原流程, 仅换 API) ----------

npcInfo = nil

function init() -- 前期初始
    cls()
    clear()
    log.info('---=== 脚本开始 ===---')
    set('锁定时间', 4)
    -- luna set 无「脚本延时/寻路延时」, 已丢弃; 走路节奏由 path.walk 自管
    t = timer()
    n = 0
    start_stone = char.gold
    npcInfo = -- NPC信息表
    {
        ym = { name = '猛犸快递', id = 0 }, -- 渔村快递(2011)
        jm = { name = '猛犸快递', id = 0 }, -- 加儿快递(3011)
        yd = { name = '斗技场向导', id = 0 }, -- 渔村→斗技场
        dy = { name = '渔村向导', id = 0 }, -- 斗技场→渔村
        jd = { name = '斗技场向导', id = 0 }, -- 加儿→斗技场
        dj = { name = '加儿向导', id = 0 }, -- 斗技场→加儿
    }
end

function drop_goods() -- 丢弃行李(清掉上次残留)
    local guard = 0
    while count_item('行李') > 0 and guard < 50 do
        drop_item('往加儿的行李', 20)
        drop_item('往渔村的行李', 20)
        guard = guard + 1
        sleep(100)
    end
end

function go_home(map_id, x, y) -- 回记录点
    map_id = map_id or 2000
    x = x or 89
    y = y or 51
    local t0 = timer()
    repeat
        send(81, 1) -- 81 mode1 = 回记录点
        sleep(300)
    until (char.map == map_id and (char.x == x or char.y == y))
    or (timer().ms - t0.ms) > 20000
    if char.map ~= map_id then log.warn('回记录点失败, 当前图: ', char.map) end
end

function my_path(x, y, map_id) -- 跨图寻路(走到目标坐标并确认到图)
    path.walk(x, y)
    for i = 1, 500 do
        sleep(10)
        if map.id == map_id and path.state() == 'idle' then return true end
    end
    return false
end

function pass_cmk(dir, id, key, map_id) -- 跨图传送(转向 + 选 NPC 传送项)
    local npcid = npcInfo[key].id > 0 and npcInfo[key].id or find_npc(key, map_id)
    send(34, dir)                                    -- 34 = L 转向
    repeat
        send(67, char.x, char.y, 1000, npcid, 4, '')     -- 67 = WN 窗口交互(选传送)
        sleep(30)
        -- con(map.id .. ' wait for ' .. id)
    until map.id == id
    sleep(50)
end

function sell_goods(key, id) -- 出售货物(把背包 9-23 格逐格卖掉)
    local npcid = npcInfo[key].id > 0 and npcInfo[key].id or find_npc(key, id)
    for i = 9, 23 do
        send(67, 15, 21, 243, npcid, 0, i .. '\\z1') -- 243 = 卖出项
    end
end

function say_reply() -- 输出报告
    n = n + 1
    if n % 10 ~= 0 then return end
    con('--------送货报告---------')
    local secs = math.max(t.sec, 1)                          -- 除零保护
    local p_stone = math.floor((char.gold - start_stone) / 10000)
    local pp_stone = math.floor((p_stone / secs) * 3600)
    con('往返送货次数: ' .. n)
    con('当前总计用时: ' .. t.str)
    con('目前获得石币: ' .. p_stone .. ' 万')
    con('每小时石币量: ' .. pp_stone .. ' 万')
end

function chg_map(id)
    repeat
        send(3, 3, 0, 15, 21, -1)
        for i = 1, 50 do
            sleep(10)
            if map.id == id then return end
        end
    until false
end

function main() -- 送货入口
    init()
    drop_goods()
    go_home()
    sleep(100)
    t = timer()
    my_path(103, 80, 2011)      -- 去渔村快递点
    sleep(100)
    repeat
        ym_id = find_npc('ym', 2011)
        send(67, 15, 21, 242, ym_id, 0, '3\\z15')
        chg_map(2000)
        walk_to(85, 80)  -- 同图走到传送向导旁
        pass_cmk(0, 130, 'yd', 2000)  -- 渔村 → 斗技场
        walk_to(56, 30, 60000)
        pass_cmk(2, 3000, 'dj', 130) -- 斗技场 → 加儿
        my_path(105, 66, 3011)  -- 去加儿快递点
        sell_goods('jm', 3011)        -- 加儿卖货
        jm_id = find_npc('jm', 3011)
        send(67, 15, 21, 242, jm_id, 0, '2\\z15')
        chg_map(3000)
        walk_to(93, 87, 60000)
        pass_cmk(0, 130, 'jd', 3000)  -- 加儿 → 斗技场
        walk_to(56, 21, 60000)
        pass_cmk(2, 2000, 'dy', 130) -- 斗技场 → 渔村
        my_path(103, 80, 2011)  -- 去渔村快递点
        sell_goods('ym', 2011)        -- 渔村卖货
        say_reply()
        -- sleep(10)
    until false
end

main() -- 送货开始






