-- battle 表全字段自检: 每行 5 个 name=value
-- 顶层字段 + 0..19 号位单位字段; 空位不打印
-- 用法: 战斗中运行(战斗外只会有顶层字段)
local top = {
  'round', 'match', 'field', 'me', 'mp',
  'bpflag', 'animflag', 'roundtime', 'inbattle',
  'alliemin', 'alliemax', 'enemymin', 'enemymax',
}

local ukeys = {
  'pos', 'name', 'freename', 'modelid', 'level',
  'player', 'hp', 'maxhp', 'hpp', 'valid',
  'dead', 'hide', 'isnew', 'poison', 'paralysis',
  'sleep', 'stone', 'drunk', 'confuse', 'status',
  'rideflag', 'ridename', 'ridelv', 'ridehp', 'ridemaxhp',
  'ridehpp', 'ready',
}

local function dump(name, keys, t)
  con('==== ' .. name .. ' ====')
  local buf = {}
  for i = 1, #keys do
    buf[#buf + 1] = keys[i] .. '=' .. tostring(t[keys[i]])
    if #buf == 5 or i == #keys then
      con(table.concat(buf, '   '))
      buf = {}
    end
  end
end

dump('battle(顶层)', top, battle)

local shown = 0
for pos = 0, 19 do
  local u = battle[pos]
  if type(u) == 'table' then
    dump('battle[' .. pos .. ']', ukeys, u)
    shown = shown + 1
  end
end

con(string.format('-- battle: 场上 %d 个位置, 每位置 %d 字段 (allies=%s enemies=%s)',
  shown, #ukeys,
  tostring(battle.allies and #battle.allies or 0),
  tostring(battle.enemies and #battle.enemies or 0)))
