-- npc 表全字段自检: 每行 5 个 name=value
-- npc 表持久化在 lib\npc.json, 只增不减; 这里最多列 10 条
-- 用法: 进图后运行一次
local keys = {'id', 'name', 'model', 'subtype'}

local ids = {}
for id in pairs(npc) do ids[#ids + 1] = id end
table.sort(ids)

local shown = 0
for i = 1, #ids do
  if shown >= 10 then break end
  local n = npc[ids[i]]
  if type(n) == 'table' then
    local buf = {}
    for j = 1, #keys do
      buf[#buf + 1] = keys[j] .. '=' .. tostring(n[keys[j]])
      if #buf == 5 or j == #keys then
        con(table.concat(buf, '   '))
        buf = {}
      end
    end
    shown = shown + 1
  end
end

con(string.format('-- npc: 共 %d 条, 已列 %d 条, 每条 %d 字段', #ids, shown, #keys))
