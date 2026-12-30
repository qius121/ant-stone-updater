-- ===================================================================
-- 战斗托管: 宠物文件 (固定位置: script\battle\battle_pet.lua —— 不可改名/改路径,
--            挪走就等于关闭宠物接管, assa 自己的动作原样发出)
--
--   引擎每回合执行一次本文件, 把"返回值"当宠物指令发出去:
--     'W|索引|目标'    索引 = 技能在 pet[槽].skill 表中的位置(0 基), 不是 skillid
--                      0 = 普攻
--     nil             放行 assa 原样
--
--   4 回合轮转 (phase = ((turn-1)%4)+1, 与人物共用同一个 turn, 由 char.lua 先算好):
--     1 普通攻击 (血最少活敌)   2 背水之战2 (自身)
--     3 破除防御 (血最少活敌)   4 防御 (自身)
--   技能名一律"前两个字"前缀查找, 不写死 skillid。
--   找不到技能 / 没战斗宠 / 没活敌 -> 退回普通攻击, 再不行 nil 放行。
--
--   规则: 必须立刻 return, 不要 sleep / 死循环 (引擎限时 200ms, 超时会
--         中断并放行 assa 的动作, 且打出 (battle file exceeded 200ms))
--   开关: assa 界面上的 "战斗托管" 复选框 = luna.ini [checkbox] battle
-- ===================================================================

local DBG = false -- 诊断行开关, 调完改成 false
local function d(s)
  if DBG then print(s) end
end

-- 查技能 -> 返回"技能在表中的索引"(0 基, 就是 W 指令第一个字段), 不是 skillid
--   1) 前两字前缀 2) 子串 3) 引擎 skill:find (它返回的也是索引)
local function pfind(t, key)
  if type(t) ~= 'table' or type(key) ~= 'string' then return nil end
  local sub, hit
  for k, v in pairs(t) do
    if type(k) == 'number' and type(v) == 'table' and type(v.name) == 'string' then
      if v.name:sub(1, #key) == key then
        -- 同一前缀可能命中多个技能: pairs 顺序每次跑都不同,
        -- 拿到第一个就 return 会让每回合放的不是同一个。固定取索引最小的。
        if hit == nil or k < hit then hit = k end
      end
      if sub == nil and v.name:find(key, 1, true) then sub = k end -- 子串兜底
    end
  end
  if hit then return hit end -- 前缀优先(防御 不会误中 破除防御)
  if sub then return sub end
  if type(t.find) == 'function' then
    local ok, r = pcall(t.find, t, key)
    if ok and type(r) == 'number' then return r end
  end
  return nil
end

-- 回合号: char.lua 在同一个回调里先算好 (__rot_pending), 这里读一次即弃;
-- 万一人物文件没跑, 自己算一遍兜底
local turn = rawget(_G, '__rot_pending')
if type(turn) ~= 'number' then
  -- 人物文件没跑过: 自己取引擎真值(每局从 1 起)
  turn = (type(battle) == 'table' and tonumber(battle.round)) or 1
  if turn < 1 then turn = 1 end
end
_G.__rot_pending = nil

-- 活敌判定: 有表 + 不死 + valid + 血 > 0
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

local best = lowest_enemy()
local function normal()
  if best then return 'W|0|' .. string.format('%X', best.pos) end
  return nil -- 没拿到表 / 没活敌: 放行 assa 原样
end

-- 战斗宠槽 char.battle 0..4 (没战斗宠 -1); 拿不到技能表就只剩普攻
local slot = (type(char) == 'table' and tonumber(char.battle)) or -1
local skills = nil
if slot >= 0 and type(pet) == 'table' and type(pet[slot]) == 'table' then
  skills = pet[slot].skill
end

-- 自己(宠物)那格 pos: 后排 0-4/10-14 = 人物, 前排 5-9/15-19 = 宠, 差 5 格
local function my_pos()
  if type(battle) ~= 'table' or not tonumber(battle.me) then return nil end
  local me = tonumber(battle.me)
  if me < 0 or me > 19 then return nil end
  if (me % 10) < 5 then
    return string.format('%X', me + 5) -- 后排 -> 本方前排
  end
  return string.format('%X', me - 5)    -- 已在前排 -> 本方后排
end

-- 放技能: W|索引|目标; 索引 = 技能在表中的位置(0 基), 不是 skillid
--   条件不满足返回 nil (调用方退回普攻)
local function cast(key, target)
  if type(skills) ~= 'table' or not target then return nil end
  local i = pfind(skills, key)
  if type(i) ~= 'number' then return nil end
  return 'W|' .. i .. '|' .. target
end

local phase = ((turn - 1) % 4) + 1
-- con('*****宠物动作*****')
if phase == 2 then
  -- 背水之战2 是自身技能(见头注释): 目标 = 本方宠物那格,
  -- 写成 best.pos 会打到血最少的敌人身上(实测 W|3|B)
  local s = cast('背水', my_pos())
  if s then return s end
elseif phase == 3 then
  local s = best and cast('破除', string.format('%X', best.pos))
  if s then return s end
elseif phase == 4 then
  -- 防御也是自身技能(见头注释): 目标 = 本方宠物那格。
  -- 这段被注释掉的话会掉到 normal() 普攻, 轮转少一格。
  local s = cast('防御', my_pos())
  if s then return s end
end

return normal()
