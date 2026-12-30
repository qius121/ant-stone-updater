-- dialog 表全字段自检: 每行 5 个 name=value
-- 66 号包驱动; 无对话框时 valid=false, 其余字段为空/0
-- 用法: 有对话框时运行效果最好
local keys = {'valid', 'type', 'id', 'npc', 'btn', 'n'}

local buf = {}
for i = 1, #keys do
  buf[#buf + 1] = keys[i] .. '=' .. tostring(dialog[keys[i]])
  if #buf == 5 or i == #keys then
    con(table.concat(buf, '   '))
    buf = {}
  end
end

if dialog.valid then
  for i = 1, dialog.n do
    con(string.format('  [%d] %s', i, tostring(dialog[i])))
  end
end

con(string.format('-- dialog: %d 个字段 + %d 行文本', #keys, dialog.n or 0))
