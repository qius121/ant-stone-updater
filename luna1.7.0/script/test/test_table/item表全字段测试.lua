-- item 表全字段自检: 每行 5 个 name=value
-- 键集与 item_slot_defaults 一致; 0-8 是装备格(where=1), 9-23 是背包格(where=0)
-- 只打印 valid=1 的格子, 空格子只在结尾汇总
-- 用法: 进图后运行一次
local keys = {
  'valid', 'index', 'where', 'name', 'memo',
  'damage', 'stack',
}

local function dump_slot(i, t)
  local buf = {}
  for j = 1, #keys do
    local k = keys[j]
    buf[#buf + 1] = k .. '=' .. tostring(t[k])
    if #buf == 5 or j == #keys then
      con(table.concat(buf, '   '))
      buf = {}
    end
  end
end

local shown, empty = 0, {}
local n = 24
for i = 0, n - 1 do
  local t = item[i]
  if t and t.valid then
    con('---- item[' .. i .. '] ----')
    dump_slot(i, t)
    shown = shown + 1
  else
    empty[#empty + 1] = i
  end
end

con(string.format('-- item: 有物 %d 格, 空 %d 格, 每格 %d 字段',
  shown, #empty, #keys))
if #empty > 0 and #empty <= 24 then
  con('-- 空格子: ' .. table.concat(empty, ','))
end
