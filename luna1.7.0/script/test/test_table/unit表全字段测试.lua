-- unit 表全字段自检: 每行 5 个 name=value
-- unit 换图不清空, 靠 mapid 区分; 这里只列当前图(char.map)的单位, 最多 8 个
-- 用法: 进图后运行一次
local keys = {
  'id', 'name', 'fname', 'type', 'subtype',
  'model', 'lv', 'x', 'y', 'dir',
  'act', 'namecolor', 'charnamecolor', 'walkable', 'height',
  'fmname', 'petname', 'petlevel', 'mapid', 'isplayer',
  'opt1', 'opt2', 'opt3', 'fc', 'profclass',
  'proflv', 'profexp', 'herofloor',
}

local function dump_one(u)
  local buf = {}
  for i = 1, #keys do
    buf[#buf + 1] = keys[i] .. '=' .. tostring(u[keys[i]])
    if #buf == 5 or i == #keys then
      con(table.concat(buf, '   '))
      buf = {}
    end
  end
end

local ids = {}
for id, u in pairs(unit) do
  if type(u) == 'table' and u.mapid == char.map then
    ids[#ids + 1] = id
  end
end
table.sort(ids)

local shown = 0
for i = 1, #ids do
  if shown >= 8 then break end
  con('---- unit[' .. ids[i] .. '] ----')
  dump_one(unit[ids[i]])
  shown = shown + 1
end

con(string.format('-- unit: 本图 %d 个, 已列 %d 个, 每单位 %d 字段, unit.n=%s',
  #ids, shown, #keys, tostring(unit.n)))
