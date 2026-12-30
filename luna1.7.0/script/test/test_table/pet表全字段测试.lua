-- pet 表全字段自检: 每行 5 个 name=value
-- 键集与 pet_slot_defaults 一致; valid=0 表示该格没有宠
-- 用法: 进图后运行一次(有宠时更完整)
local keys = {
  'valid', 'index', 'name', 'fname', 'grano',
  'level', 'hp', 'maxhp', 'mp', 'maxmp',
  'exp', 'maxexp', 'atk', 'def', 'agi',
  'ai', 'earth', 'water', 'fire', 'wind',
  'maxskill', 'chnameflag', 'trn', 'fusion', 'rideflg',
}

local function dump_slot(i, p)
  local buf = {}
  for j = 1, #keys do
    local k = keys[j]
    buf[#buf + 1] = k .. '=' .. tostring(p[k])
    if #buf == 5 or j == #keys then
      con(table.concat(buf, '   '))
      buf = {}
    end
  end
end

local shown, empty = 0, {}
for i = 0, 4 do
  local p = pet[i]
  if p and p.valid then
    con('---- pet[' .. i .. '] ----')
    dump_slot(i, p)
    shown = shown + 1
  else
    empty[#empty + 1] = i
  end
end

con(string.format('-- pet: 有宠 %d 格, 空 %d 格 [%s], 每格 %d 字段',
  shown, #empty, table.concat(empty, ','), #keys))
