-- ===================================================================
-- 战斗托管: 人物文件 (固定位置: script\battle\battle_char.lua —— 不可改名/改路径)
--   'H|目标'        普通攻击
--   'J|装备位|目标' 放精灵 (装备位 = magic 表 index)
--   nil             放行 assa 原样
--   精灵名前两字模糊查找; 查不到/条件不满足 -> 普通攻击
--   立刻 return, 别 sleep (引擎 200ms 看门狗)
-- ===================================================================
local DBG = false -- 诊断行开关, 调完改成 false

local function d(s)
  if DBG then print(s) end
end

-- 查精灵: 1) 前两字前缀 2) 子串 3) 引擎 magic:find (strstr)
-- 三层都不中才认定"没学这个精灵"
local function pfind(t, key)
  if type(t) ~= 'table' or type(key) ~= 'string' then return nil end
  local sub, hit, hitvi
  for _, v in pairs(t) do
    if type(v) == 'table' and type(v.name) == 'string' then
      if v.name:sub(1, #key) == key then
        -- 前缀可能同时命中多个(大地之力/大地之盾 都以"大地"开头):
        -- pairs 顺序每次跑都不一样, 拿到第一个就 return 的话
        -- 每回合放出来的不是同一个精灵(实测 J|0|16 和 J|1|16 交替出现)。
        -- 固定取 index 最小的; 想指定某一个就用更长的名字前缀(如 "大地之力")。
        local vi = tonumber(v.index) or math.huge
        if not hit or vi < hitvi then hit, hitvi = v, vi end
      end
      sub = sub or (v.name:find(key, 1, true) and v) -- 子串兜底
    end
  end
  if hit then return hit end -- 前缀优先(防御 不会误中 破除防御)
  if sub then return sub end
  if type(t.find) == 'function' then
    local ok, r = pcall(t.find, t, key)
    if ok and type(r) == 'table' then return r end
  end
  return nil
end

-- 回合号: 直接用引擎真值 battle.round (每局从 1 起, 换局自动归 1)。
-- 原来那套「全员 isnew 归 1 + round 变小兜底 + __rot_st 自维护计数」已删除:
-- battle.round 现在 BC 到就刷新、新局先归 0 再 ++ 成 1, 不再滞后也不再跨局串号。
local function rot_turn()
  local r = (type(battle) == 'table' and tonumber(battle.round)) or 0
  if r < 1 then r = 1 end -- 兜底: 真值拿不到就当第 1 回合
  return r
end

-- 对方存活数: 与 lowest_enemy 同一套判定 (valid + 未死 + hp>0)
local function alive_enemies()
  if type(battle) ~= 'table' or type(battle.enemies) ~= 'table' then return 0 end
  local n = 0
  for _, u in pairs(battle.enemies) do
    if type(u) == 'table' and u.valid and not u.dead and (u.hp or 0) > 0 then n = n + 1 end
  end
  return n
end

local function lowest_enemy()
  if type(battle) ~= 'table' or type(battle.enemies) ~= 'table' then return nil end
  local best, bestHp
  for _, u in pairs(battle.enemies) do
    if type(u) == 'table' and u.hp and u.hp > 0 and not u.dead and u.valid then
      if not bestHp or u.hp < bestHp then best, bestHp = u, u.hp end
    end
  end
  return best
end

local function dead_ally()
  if type(battle) ~= 'table' or type(battle.allies) ~= 'table' then return nil end
  local hit
  for _, u in pairs(battle.allies) do
    if type(u) == 'table' and u.pos and (u.dead or (u.hp and u.hp <= 0)) then
      hit = hit or u
      if u.player then return u end
    end
  end
  return hit
end

-- 我方(含自己/宠物)有人血量低于 pct% 就返回那个单位, 否则 nil
-- hpp 是引擎算好的 0..100, 不用自己拿 maxhp 除; 死人 hpp=0, 由 not u.dead 挡掉
local function ally_low_hp(pct)
  if type(battle) ~= 'table' or type(battle.allies) ~= 'table' then return nil end
  for _, u in pairs(battle.allies) do
    if type(u) == 'table' and u.valid and not u.dead
      and u.hpp and u.hpp < pct then
      return u
    end
  end
  return nil
end

-- 放精灵; 失败返回 nil + 原因(诊断)。不做 MP 判断: 气力字段不可信, MP 一定够
local function cast(key, target, need_dead)
  if not target then return nil, 'no target' end
  local m = pfind(magic, key)
  if not m or m.index == nil then return nil, 'no magic:' .. key end
  local idx = tonumber(m.index)
  if not idx then return nil, 'no magic:' .. key end
  if need_dead and tonumber(m.deadtargetflag) == 0 then
    return nil, 'cannot cast on corpse:' .. key
  end
  -- 装备位发的是十六进制(SaSH: J|%1|%2 两边都 toQString(x,16))。
  -- 0..9 两种进制一样, 到 10 以上必须是 A/B/..., 否则发到别的格子上去。
  return string.format('J|%X|%s', idx, target)
end

-- ===== 战宠飞了自动轮换 (每局重置) =====
-- 返回 'S|槽位' 时, 引擎会把本回合 assa 的出手包(协议14)改写成换宠包。
-- 不能用 send() 单独发: 那和多发的 14 包抢, 服务端只认回合内那一条指令。
-- 判"飞"用 BC 战场表: 我的宠物格 me+5 空了(与 luna_petfly.c 同判据)。
-- 不用 char.battle == -1 —— 客户端槽位宠飞时会抖动, 实测不可靠。
--   队列 = 有效且活着的宠, 排除"骑宠 + 首次出战宠", 升序
--   队列空了就放弃换宠, 等下一局 battle.match 变化自动重建
local function pet_on_field()
  local me = battle.me
  local u
  if not me or me < 0 then return true end     -- 没位置信息: 当"有", 防误触发
  u = battle[me + 5]
  if not u then return false end               -- 格子没单位 = 飞了/收回
  -- 死而不飞: 格子还在(有 modelid/level/maxhp), 按规格不触发
  return (u.modelid or 0) > 0 or (u.level or 0) > 0 or (u.maxhp or 0) > 0
end

function auto_pet()
  if g_petMatch ~= battle.match then          -- 新的一局
    g_petMatch  = battle.match
    g_petQueue  = {}
    for i = 0, 4 do
      local p = pet[i]
      if p and p.valid and (p.hp or 0) > 0
         and i ~= char.ride and i ~= char.battle then
        g_petQueue[#g_petQueue + 1] = i
      end
    end
    g_petTarget, g_petSent, g_petSeen, g_petWait = nil, false, false, 0
  end

  if pet_on_field() then                      -- 场上还有宠
    g_petSeen, g_petTarget, g_petSent, g_petWait = true, nil, false, 0
    return nil
  end

  if not g_petSeen then return nil end        -- 开局还没上过宠, 别抢首次出战

  -- 已发过换宠: 等 BC 回填。宠飞 -> 下份 BC 才看到空格 -> assa 下个出手包
  -- 才被改写成 S|n -> 再下一份 BC 才回填, 所以至少给 2 回合宽限,
  -- 3 回合还空才判这只失败换下一只(原来 1 回合就放弃, 会连跳好几只)
  if g_petSent and g_petTarget then
    g_petWait = g_petWait + 1
    if g_petWait >= 3 then
      g_petTarget, g_petSent, g_petWait = nil, false, 0
    end
  end

  if not g_petTarget then
    if #g_petQueue == 0 then return nil end   -- 轮转完了 -> 放弃换宠
    g_petTarget = table.remove(g_petQueue, 1)
    g_petWait = 0
  end

  g_petSent = true
  con('战宠已飞, 换宠 -> S|' .. g_petTarget)
  return 'S|' .. g_petTarget
end

local turn = rot_turn()
_G.__rot_pending = turn

local best = lowest_enemy()
local function normal()
  if best then return 'H|' .. string.format('%X', best.pos) end
  return nil
end

local phase = ((turn - 1) % 5) + 1

-- 大地=全场(16) 毒雾=敌方全体(15) 恩惠=我方全体(14) 复活=单体
-- 目标数字: 14=我方全体 15=敌方全体 16=全场
-- 轮转: 5 回合一个周期, 第 6 回合回到 1
--   1=大地(放地) 2=昏睡(放睡) 3,4=普攻 5=复活/恩惠
-- 每局 turn 归 1 -> phase 同步归 1, 每局都从放地起手
local ss = string.format('**********这是第: %d 局战斗**********', battle.match)
if turn == 1 then con(ss) end
con(string.format('---====当前回合数: %d ====---', battle.round))
local n = alive_enemies()
local s, why
-- local pc = auto_pet()
-- if pc then return pc end            -- 本回合改成换宠, 不再出招
if phase == 1 then
  if n > 2 then
    s, why = cast('大地', '16')
  end
elseif phase == 2 then
  if n > 3 then
    s, why = cast('昏睡', '15')
  end
elseif phase == 3 then
  local dd = dead_ally()
  if dd then
    d('#' .. turn .. ' dead ally pos=' .. tostring(dd.pos))
    s, why = cast('复活', string.format('%X', dd.pos), true)
  elseif ally_low_hp(70) then   -- 我方有人血量 <50% 才放恩惠
    s, why = cast('恩惠', '14')
  end                           
  -- 条件不满足 s 留 nil -> 下面 s or normal() 普攻
end

local ret = s or normal()

return ret
