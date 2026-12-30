-- map 表全字段自检: 每行 5 个 name=value
-- 键集: id/width/height/name 是封包写入的固定键(x/y 为内存现读, 不预建)
-- 用法: 进图后运行一次
local keys = {
  'id', 'width', 'height', 'name',
  'x', 'y',
}

local buf = {}
for i = 1, #keys do
  local k = keys[i]
  buf[#buf + 1] = k .. '=' .. tostring(map[k])
  if #buf == 5 or i == #keys then
    con(table.concat(buf, '   '))
    buf = {}
  end
end
con(string.format('-- map: %d 个字段', #keys))
