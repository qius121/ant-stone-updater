-- bag 表全字段自检: 每行 5 个 name=value
-- bag.item: 60 格(0..59), 9 字段; bag.pet: 50 格(0..49), 宠物字段
-- 只打印 valid=true 的格子
-- 用法: 进图后运行一次
local ikeys = {
  'valid', 'index', 'name', 'name2', 'color',
  'memo', 'modelid', 'field', 'target', 'level',
  'sendflag',
}

local pkeys = {
  'valid', 'index', 'kubun', 'name', 'freename',
  'grano', 'level', 'hp', 'maxhp', 'mp',
  'maxmp', 'exp', 'maxexp', 'atk', 'def',
  'quick', 'ai', 'earth', 'water', 'fire',
  'wind', 'maxskill', 'changenameflag', 'trn',
}

local function dump(tag, keys, t)
  con('---- ' .. tag .. ' ----')
  local buf = {}
  for i = 1, #keys do
    buf[#buf + 1] = keys[i] .. '=' .. tostring(t[keys[i]])
    if #buf == 5 or i == #keys then
      con(table.concat(buf, '   '))
      buf = {}
    end
  end
end

local ni, np = 0, 0
for i = 0, 59 do
  local v = bag.item[i]
  if type(v) == 'table' and v.valid then dump('bag.item[' .. i .. ']', ikeys, v); ni = ni + 1 end
end
for i = 0, 49 do
  local v = bag.pet[i]
  if type(v) == 'table' and v.valid then dump('bag.pet[' .. i .. ']', pkeys, v); np = np + 1 end
end

con(string.format('-- bag: item 有物 %d/60 格(%d 字段), pet 有宠 %d/50 格(%d 字段)',
  ni, #ikeys, np, #pkeys))
